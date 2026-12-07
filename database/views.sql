USE uni;
GO

/*
=========================================================
   VIEWS
   CREATE OR ALTER بيخلي الملف يتشغل أكتر من مرة من غير error.
=========================================================
*/

-- ---------------------------------------------------------
-- 1. كل الاشتراكات بتفاصيل العضو والخطة وحالة الدفع
-- ---------------------------------------------------------
CREATE OR ALTER VIEW vw_MemberSubscriptions
AS
SELECT
    S.subscription_id,
    M.member_id,
    M.first_name + ' ' + M.last_name AS member_name,
    M.phone,
    B.branch_name,
    PL.plan_name,
    S.starting_date,
    S.end_date,
    S.agreed_price,
    S.sub_status,
    CASE WHEN S.sub_status = 'Active'
         THEN DATEDIFF(DAY, CAST(GETDATE() AS DATE), S.end_date)
    END                                AS days_left,
    ISNULL(P.payment_status, 'Unpaid') AS payment_status
FROM Subscriptions AS S
JOIN Members  AS M  ON S.member_id = M.member_id
JOIN Branches AS B  ON M.branch_id = B.branch_id
JOIN Plans    AS PL ON S.plan_id   = PL.plan_id
LEFT JOIN Payments AS P
    ON P.subscription_id = S.subscription_id;
GO

-- ---------------------------------------------------------
-- 2. الحصص المجدولة والمقاعد المتاحة
-- (الحجز بيتحسب بحالة 'Booked' زي ما الـ trigger بيعمل)
-- ---------------------------------------------------------
CREATE OR ALTER VIEW vw_ClassAvailability
AS
SELECT
    C.class_id,
    C.class_name,
    C.class_date,
    C.start_time,
    C.end_time,
    B.branch_name,
    T.first_name + ' ' + T.last_name        AS trainer_name,
    C.capacity,
    ISNULL(BK.booked_count, 0)              AS booked_count,
    C.capacity - ISNULL(BK.booked_count, 0) AS available_seats,
    CASE WHEN ISNULL(BK.booked_count, 0) < C.capacity
         THEN 'Available' ELSE 'Full'
    END                                     AS seat_status
FROM Classes AS C
JOIN Trainers AS T ON C.trainer_id = T.trainer_id
JOIN Branches AS B ON C.branch_id  = B.branch_id
LEFT JOIN (
    SELECT class_id, COUNT(*) AS booked_count
    FROM Class_Bookings
    WHERE booking_status = 'Booked'
    GROUP BY class_id
) AS BK
    ON BK.class_id = C.class_id
WHERE C.status_class = 'Scheduled';
GO

-- ---------------------------------------------------------
-- 3. بيانات المدربين من غير المرتب (آمنة للـ GUI)
-- ---------------------------------------------------------
CREATE OR ALTER VIEW vw_TrainerPublicInfo
AS
SELECT
    T.trainer_id,
    T.first_name + ' ' + T.last_name AS trainer_name,
    T.specialization,
    B.branch_name,
    T.phone,
    T.email
FROM Trainers AS T
JOIN Branches AS B ON T.branch_id = B.branch_id
WHERE T.is_active = 1;
GO
