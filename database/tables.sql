USE uni;
GO

/*
=========================================================
   TABLES
=========================================================
*/

-- ---------------------------------------------------------
-- 1. Gym branches and their operational status
-- ---------------------------------------------------------
CREATE TABLE Branches(
    branch_id INT IDENTITY(1,1) PRIMARY KEY,
    branch_name VARCHAR(100) NOT NULL,
    address VARCHAR(255) NOT NULL,
    phone VARCHAR(20) UNIQUE,
    opening_date DATE NOT NULL CHECK (opening_date <= CAST(GETDATE() AS DATE)),
    status VARCHAR(20) NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Closed'))
);

-- ---------------------------------------------------------
-- 2. Trainers assigned to branches with salary and status
-- ---------------------------------------------------------
CREATE TABLE Trainers (
    trainer_id INT IDENTITY(1,1) PRIMARY KEY,
    branch_id INT NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    email VARCHAR(100) UNIQUE,
    specialization VARCHAR(100) NOT NULL,
    hire_date DATE NOT NULL CHECK (hire_date <= CAST(GETDATE() AS DATE)),
    salary DECIMAL(10,2) NOT NULL CHECK (salary >= 0),
    is_active BIT NOT NULL DEFAULT 1,

    CONSTRAINT uq_Trainers_Trainer_Branch
        UNIQUE (trainer_id, branch_id),

    CONSTRAINT fk_Trainers_Branches
        FOREIGN KEY (branch_id)
        REFERENCES Branches(branch_id)
);
GO

-- ---------------------------------------------------------
-- 3. Gym members registered under a specific branch
-- ---------------------------------------------------------
CREATE TABLE Members (
    member_id INT IDENTITY(1,1) PRIMARY KEY,
    branch_id INT NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    email VARCHAR(100) UNIQUE,
    date_of_birth DATE NOT NULL CHECK (date_of_birth < CAST(GETDATE() AS DATE)),
    gender VARCHAR(10) NOT NULL CHECK (gender IN ('Male', 'Female')),
    join_date DATE NOT NULL CHECK (join_date <= CAST(GETDATE() AS DATE)),
    is_active BIT NOT NULL DEFAULT 1,

    CONSTRAINT uq_Members_Member_Branch
        UNIQUE (member_id, branch_id),

    CONSTRAINT fk_Members_Branches
        FOREIGN KEY (branch_id)
        REFERENCES Branches(branch_id)
);
GO

-- ---------------------------------------------------------
-- 4. Membership plans with duration and base pricing
-- ---------------------------------------------------------
CREATE TABLE Plans (
    plan_id INT IDENTITY(1,1) PRIMARY KEY,
    plan_name VARCHAR(50) NOT NULL UNIQUE,
    duration_months INT NOT NULL CHECK (duration_months > 0),
    price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
    description VARCHAR(255),
    is_active BIT NOT NULL DEFAULT 1
);

-- ---------------------------------------------------------
-- 5. Member subscriptions linked to plans and validity dates
-- ---------------------------------------------------------
CREATE TABLE Subscriptions (
    subscription_id INT IDENTITY(1,1) PRIMARY KEY,
    member_id INT NOT NULL,
    plan_id INT NOT NULL,
    starting_date DATE NOT NULL,
    end_date DATE NOT NULL ,
    agreed_price DECIMAL(10,2) NOT NULL CHECK (agreed_price >= 0),
    sub_status VARCHAR (20) NOT NULL DEFAULT 'Active' CHECK (sub_status IN ('Active', 'Expired', 'Cancelled')),

    CONSTRAINT fk_Subscriptions_Members
        FOREIGN KEY (member_id)
        REFERENCES Members(member_id),

    CONSTRAINT fk_Subscriptions_Plans
        FOREIGN KEY (plan_id)
        REFERENCES Plans(plan_id),

    CONSTRAINT chk_Subscriptions_Dates
        CHECK (end_date >= starting_date)
);

-- ---------------------------------------------------------
-- 6. Payment records for each subscription
-- ---------------------------------------------------------
CREATE TABLE Payments (
    payment_id INT IDENTITY(1,1) PRIMARY KEY,
    subscription_id INT NOT NULL UNIQUE,
    amount DECIMAL(10,2) NOT NULL CHECK (amount > 0),
    payment_date DATETIME NOT NULL DEFAULT GETDATE(),
    payment_method VARCHAR(20) NOT NULL CHECK (payment_method IN ('Cash', 'Card', 'Transfer')),
    payment_status VARCHAR(20) NOT NULL DEFAULT 'Paid' CHECK (payment_status IN ('Paid', 'Pending', 'Refunded')),
    transaction_reference VARCHAR(100) NOT NULL UNIQUE,

    CONSTRAINT fk_Payments_Subscriptions
        FOREIGN KEY (subscription_id)
        REFERENCES Subscriptions(subscription_id)
);

-- ---------------------------------------------------------
-- 7. Member check-in and check-out logs per branch
-- ---------------------------------------------------------
CREATE TABLE Attendance (
    attendance_id INT IDENTITY(1,1) PRIMARY KEY ,
    member_id INT NOT NULL ,
    branch_id INT NOT NULL ,
    check_in DATETIME NOT NULL DEFAULT GETDATE(),
    check_out DATETIME NULL,

    CONSTRAINT fk_Attendance_Members
        FOREIGN KEY (member_id, branch_id)
        REFERENCES Members(member_id, branch_id),

    CONSTRAINT chk_Attendance_CheckOut
        CHECK (check_out IS NULL OR check_out > check_in)
);

-- ---------------------------------------------------------
-- 8. Scheduled classes with trainer, time slot, and capacity
-- ---------------------------------------------------------
CREATE TABLE Classes(
    class_id INT IDENTITY(1,1) PRIMARY KEY,
    branch_id INT NOT NULL ,
    trainer_id INT NOT NULL,
    class_name VARCHAR(100) NOT NULL,
    class_date DATE NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    capacity INT NOT NULL CHECK (capacity>0),
    status_class VARCHAR(20) NOT NULL DEFAULT 'Scheduled' CHECK (status_class IN ('Scheduled', 'Completed', 'Cancelled')),

    CONSTRAINT fk_Classes_Trainers
        FOREIGN KEY (trainer_id, branch_id)
        REFERENCES Trainers(trainer_id, branch_id),

    CONSTRAINT chk_Classes_EndTime
        CHECK (end_time > start_time)
);

-- ---------------------------------------------------------
-- 9. Class bookings and attendance status per member
-- ---------------------------------------------------------
CREATE TABLE Class_Bookings(
    booking_id INT IDENTITY(1,1) PRIMARY KEY, 
    member_id INT NOT NULL,
    class_id INT NOT NULL ,
    booking_date DATETIME NOT NULL DEFAULT GETDATE(),
    booking_status VARCHAR(20) NOT NULL DEFAULT 'Booked' CHECK (booking_status IN ('Booked', 'Attended', 'Cancelled')),

    CONSTRAINT fk_member_classBooking 
        FOREIGN KEY (member_id) 
        REFERENCES Members(member_id),
        
    CONSTRAINT fk_classes_classBooking
        FOREIGN KEY (class_id) 
        REFERENCES Classes(class_id)
);

-- Prevents duplicate active bookings for the same member and class while allowing rebooking after cancellation
CREATE UNIQUE INDEX uq_member_class_active
ON Class_Bookings (member_id, class_id)
WHERE booking_status <> 'Cancelled';

-- ---------------------------------------------------------
-- 10. Master catalog of gym equipment items
-- ---------------------------------------------------------
CREATE TABLE Equipments(
    equipment_id INT IDENTITY(1,1) PRIMARY KEY,
    equipment_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL,
    purchase_date DATE NOT NULL CHECK(purchase_date <= CAST(GETDATE() AS DATE)),
    description VARCHAR(255)
);

-- ---------------------------------------------------------
-- 11. Equipment quantities and condition per branch
-- ---------------------------------------------------------
CREATE TABLE Branch_Equipment(
    branch_equipment_id INT IDENTITY(1,1) PRIMARY KEY,
    branch_id INT NOT NULL,
    equipment_id INT NOT NULL,
    quantity INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),
    condition_status VARCHAR(30) NOT NULL DEFAULT 'Good' CHECK (condition_status IN ('Good', 'Needs Maintenance', 'Damaged')),
    last_updated DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_Branch_Equipment
        UNIQUE (branch_id, equipment_id),

    CONSTRAINT fk_Branch_Equipment_Branches
        FOREIGN KEY (branch_id)
        REFERENCES Branches(branch_id),

    CONSTRAINT fk_Branch_Equipment_Equipments
        FOREIGN KEY (equipment_id)
        REFERENCES Equipments(equipment_id)
);
