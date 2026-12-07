USE uni;
GO

/*
=========================================================
   INDEXES
   SQL Server بيعمل index تلقائي للـ PRIMARY KEY والـ UNIQUE،
   لكن مبيعملش للـ FOREIGN KEY. الـ 3 دول بيخدموا الـ triggers
   اللي بتتنفذ مع كل حجز وكل حصة جديدة.
=========================================================
*/

-- 1. بيخدم check_booking و check_attendance
--    (بيدوروا على اشتراك Active للعضو في كل حجز وكل check-in)
CREATE NONCLUSTERED INDEX ix_Subscriptions_Member_Status
ON Subscriptions (member_id, sub_status)
INCLUDE (starting_date, end_date, plan_id, agreed_price);
GO

-- 2. بيخدم trigger تعارض جدول المدرب (check_classes)
CREATE NONCLUSTERED INDEX ix_Classes_Trainer_Date
ON Classes (trainer_id, class_date)
INCLUDE (start_time, end_time, status_class);
GO

-- 3. بيخدم عدّ الحجوزات في trigger الـ capacity وكويري المقاعد المتاحة
CREATE NONCLUSTERED INDEX ix_ClassBookings_Class_Status
ON Class_Bookings (class_id, booking_status);
GO
