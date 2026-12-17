USE uni
GO

-- =========================================
-- 1. Branches Trigger: trg_prevent_close_branch
-- Blocks closing a branch that still has active members or trainers
-- =========================================
CREATE TRIGGER trg_prevent_close_branch
ON Branches
AFTER UPDATE
AS
BEGIN
    -- Check for active members or trainers
    IF EXISTS (
        SELECT 1 FROM inserted i
        JOIN deleted d ON i.branch_id = d.branch_id
        WHERE d.status = 'Active' AND i.status = 'Closed'
          AND (
              EXISTS (SELECT 1 FROM Members m WHERE m.branch_id = i.branch_id AND m.is_active = 1)
              OR EXISTS (SELECT 1 FROM Trainers t WHERE t.branch_id = i.branch_id AND t.is_active = 1)
          )
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, 'Cannot close a branch that still has active members or trainers.', 1;
    END;
END;
GO

-- =========================================
-- 2. Trainers Trigger: trg_check_trainer_branch
-- Blocks assigning a trainer to a closed branch
-- =========================================
CREATE TRIGGER trg_check_trainer_branch
ON Trainers
AFTER INSERT, UPDATE
AS
BEGIN
    IF NOT UPDATE(branch_id) RETURN;

    -- Check branch status
    IF EXISTS (
        SELECT 1 FROM inserted i
        JOIN Branches b ON i.branch_id = b.branch_id
        WHERE b.status <> 'Active'
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50002, 'Cannot assign a trainer to a closed branch.', 1;
    END;
END;
GO

-- =========================================
-- 3. Members Trigger: trg_check_member_branch_status
-- Blocks registering a member in a closed branch
-- =========================================
CREATE TRIGGER trg_check_member_branch_status
ON Members
AFTER INSERT, UPDATE
AS
BEGIN
    IF NOT UPDATE(branch_id) RETURN;

    -- Check branch status
    IF EXISTS (
        SELECT 1 FROM inserted i
        JOIN Branches b ON i.branch_id = b.branch_id
        WHERE b.status <> 'Active'
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50003, 'Cannot register a member in a closed branch.', 1;
    END;
END;
GO

-- =========================================
-- 4. Subscriptions Trigger: Prevent_Expired_Activation
-- Blocks activating a subscription whose end date has passed
-- =========================================
CREATE TRIGGER Prevent_Expired_Activation
ON Subscriptions
AFTER INSERT, UPDATE
AS
BEGIN
    -- Check subscription end date
    IF EXISTS (
        SELECT *
        FROM inserted -- temp table of the new rows
        WHERE sub_status = 'Active'
        AND end_date < CAST(GETDATE() AS DATE)
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50004, 'Cannot activate expired subscription', 1;
    END
END;
GO

-- =========================================
-- 5. Payments Trigger: check_Payment_Amount
-- A Paid payment must equal the subscription's agreed_price
-- (one payment per subscription is enforced by UNIQUE on subscription_id)
-- =========================================
CREATE TRIGGER check_Payment_Amount
ON Payments
AFTER INSERT, UPDATE
AS
BEGIN
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN Subscriptions s
            ON i.subscription_id = s.subscription_id
        WHERE i.payment_status = 'Paid'
          AND i.amount <> s.agreed_price
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50005, 'Payment amount must equal the agreed price', 1;
    END
END;
GO


-- =========================================
-- 6. Procedure: Update_Expired_Subscriptions
-- Changes status from Active to Expired when the end date passes
-- =========================================
CREATE PROCEDURE Update_Expired_Subscriptions
AS
BEGIN
    UPDATE Subscriptions
    SET sub_status = 'Expired'
    WHERE end_date < CAST(GETDATE() AS DATE)
    AND sub_status = 'Active';
END;
GO

-- =========================================
-- 7. Classes Trigger: check_classes
-- Validates trainer/branch and prevents trainer schedule conflicts
-- =========================================
CREATE TRIGGER check_classes
ON Classes
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Check trainer and branch
    IF EXISTS (
        SELECT 1
        FROM inserted I
        JOIN Trainers T
            ON I.trainer_id = T.trainer_id
        JOIN Branches B 
            ON I.branch_id = B.branch_id 
        WHERE I.status_class = 'Scheduled'
          AND (T.branch_id <> I.branch_id
           OR T.is_active = 0
           OR B.status <> 'Active')
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50006, 'Invalid trainer or branch', 1;
    END;

    -- Check trainer schedule conflict
    IF EXISTS (
        SELECT 1
        FROM inserted I
        JOIN Classes C
            ON I.trainer_id = C.trainer_id
           AND I.class_date = C.class_date
           AND I.class_id <> C.class_id
        WHERE C.status_class <> 'Cancelled'
          AND I.status_class <> 'Cancelled'
          AND I.start_time < C.end_time
          AND I.end_time > C.start_time
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50007, 'Trainer has another class at this time', 1;
    END;
END;
GO

-- =========================================
-- 8. Class Booking Trigger: check_booking
-- Validates class, member, subscription and capacity
-- =========================================
CREATE TRIGGER check_booking
ON Class_Bookings
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Check class availability
    IF EXISTS (
        SELECT 1
        FROM inserted I 
        JOIN Classes C 
            ON I.class_id = C.class_id
        WHERE C.status_class <> 'Scheduled'
          AND I.booking_status = 'Booked'
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50008, 'Class is not available', 1;
    END;

    -- Check member activity
    IF EXISTS (
        SELECT 1
        FROM inserted I
        JOIN Members M
            ON I.member_id = M.member_id
        WHERE M.is_active = 0
          AND I.booking_status = 'Booked'
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50009, 'Member is not active', 1;
    END;

    -- Check valid subscription
    IF EXISTS (
        SELECT 1
        FROM inserted I
        JOIN Classes C
            ON I.class_id = C.class_id
        WHERE I.booking_status = 'Booked'
          AND NOT EXISTS (
            SELECT 1
            FROM Subscriptions S
            WHERE S.member_id = I.member_id
              AND S.sub_status = 'Active' 
              AND S.starting_date <= C.class_date
              AND S.end_date >= C.class_date
        )
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50010, 'No valid subscription', 1;
    END;

    -- Check class capacity
    IF EXISTS (
        SELECT 1
        FROM Classes C
        JOIN (
            SELECT DISTINCT class_id
            FROM inserted
            WHERE booking_status = 'Booked'
        ) I
            ON C.class_id = I.class_id
        WHERE (
            SELECT COUNT(*)
            FROM Class_Bookings CB
            WHERE CB.class_id = C.class_id
              AND CB.booking_status = 'Booked'
        ) > C.capacity
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50011, 'Class is fully booked', 1;
    END;
END;
GO

-- =========================================
-- 9. Attendance Trigger: check_attendance
-- Validates subscription, branch status and duplicate check-in
-- =========================================
CREATE TRIGGER check_attendance
ON Attendance
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Check member and subscription
    IF EXISTS (
        SELECT 1
        FROM inserted I
        WHERE NOT EXISTS (
            SELECT 1
            FROM Members M
            JOIN Subscriptions S
                ON M.member_id = S.member_id
            WHERE M.member_id = I.member_id
              AND M.is_active = 1
              AND S.sub_status = 'Active'
              AND I.check_in >= S.starting_date
              AND I.check_in < DATEADD(DAY, 1, S.end_date)
        )
    )
    BEGIN
        ROLLBACK TRANSACTION; 
        THROW 50012, 'Member has no valid subscription', 1;
    END;

    -- Check branch activity
    IF EXISTS (
        SELECT 1
        FROM inserted I
        JOIN Branches B
            ON I.branch_id = B.branch_id
        WHERE B.status <> 'Active'
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50013, 'Branch is not active', 1;
    END;

    -- Check if member is already checked in
    IF EXISTS (
        SELECT 1
        FROM inserted I
        JOIN Attendance A
            ON I.member_id = A.member_id
        WHERE A.check_out IS NULL
          AND I.attendance_id <> A.attendance_id
          AND A.check_in > DATEADD(HOUR, -12, I.check_in)
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50014, 'Member is already checked in', 1;
    END;
END;
GO

-- =========================================
-- 10. Branch_Equipment Trigger: trg_check_equipment_branch
-- Blocks assigning equipment to a closed branch
-- =========================================
CREATE TRIGGER trg_check_equipment_branch
ON Branch_Equipment
AFTER INSERT, UPDATE
AS
BEGIN
    -- Check branch status
    IF EXISTS (
        SELECT 1 FROM inserted i
        JOIN Branches b ON i.branch_id = b.branch_id
        WHERE b.status = 'Closed'
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50015,
        'Cannot assign equipment to a closed branch.',
        1;
    END;
END;
GO

-- =========================================
-- 11. Branch_Equipment Trigger: trg_Update_Equipment_Date
-- Refreshes last_updated whenever a row is updated
-- =========================================
CREATE TRIGGER trg_Update_Equipment_Date
ON Branch_Equipment
AFTER UPDATE
AS
BEGIN
    -- Update last_updated
    UPDATE be
    SET last_updated = GETDATE()
    FROM Branch_Equipment be
    INNER JOIN inserted i
    ON be.branch_equipment_id = i.branch_equipment_id;
END;
GO
