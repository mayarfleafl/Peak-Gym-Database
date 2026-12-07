USE uni;
GO

/*
=========================================================
   INDEXES
=========================================================
*/

-- 1. Supports check_booking and check_attendance triggers
CREATE NONCLUSTERED INDEX ix_Subscriptions_Member_Status
ON Subscriptions (member_id, sub_status)
INCLUDE (starting_date, end_date, plan_id, agreed_price);
GO

-- 2. Supports the trainer schedule conflict trigger (check_classes)
CREATE NONCLUSTERED INDEX ix_Classes_Trainer_Date
ON Classes (trainer_id, class_date)
INCLUDE (start_time, end_time, status_class);
GO

-- 3. Supports booking counts in the capacity trigger and available seats queries
CREATE NONCLUSTERED INDEX ix_ClassBookings_Class_Status
ON Class_Bookings (class_id, booking_status);
GO
