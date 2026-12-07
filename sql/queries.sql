USE uni;
GO

/*
=========================================================
   BRANCHES
=========================================================
*/

-- 1. Display Total Active Members in Each Branch
SELECT
    B.branch_name,
    COUNT(M.member_id) AS active_members_count
FROM Branches AS B
JOIN Members AS M
    ON B.branch_id = M.branch_id
WHERE M.is_active = 1
GROUP BY B.branch_name;


-- 2. Display Active Branches Without Trainers
SELECT
    B.branch_id,
    B.branch_name
FROM Branches AS B
WHERE B.status = 'Active'
    AND B.branch_id NOT IN (
        SELECT T.branch_id
        FROM Trainers AS T
    );


-- 3. Display Average Trainer Salary in Each Branch
SELECT
    B.branch_id,
    B.branch_name,
    AVG(T.salary) AS average_salary
FROM Branches AS B
JOIN Trainers AS T
    ON B.branch_id = T.branch_id
GROUP BY
    B.branch_id,
    B.branch_name
HAVING AVG(T.salary) > 6000;


/*
=========================================================
   TRAINERS
=========================================================
*/

-- 4. Display Trainers and Their Upcoming Scheduled Classes
SELECT
    T.first_name + ' ' + T.last_name AS trainer_name,
    C.class_name,
    C.class_date,
    C.start_time,
    C.end_time
FROM Trainers AS T
JOIN Classes AS C
    ON T.trainer_id = C.trainer_id
WHERE C.status_class = 'Scheduled'
    AND T.is_active = 1
    AND C.class_date >= CAST(GETDATE() AS DATE);


/*
=========================================================
   MEMBERS
=========================================================
*/

-- 5. Display Members with More Than Five Visits
SELECT
    M.member_id,
    M.first_name,
    M.last_name,
    COUNT(A.check_in) AS total_visits
FROM Members AS M
JOIN Attendance AS A
    ON M.member_id = A.member_id
GROUP BY
    M.member_id,
    M.first_name,
    M.last_name
HAVING COUNT(A.check_in) > 5;


-- 6. Display Members Who Attended Classes
SELECT
    M.first_name + ' ' + M.last_name AS member_name,
    C.class_name,
    C.class_date
FROM Class_Bookings AS CB
JOIN Members AS M
    ON CB.member_id = M.member_id
JOIN Classes AS C
    ON CB.class_id = C.class_id
WHERE CB.booking_status = 'Attended';


/*
=========================================================
   SUBSCRIPTIONS AND PAYMENTS
=========================================================
*/

-- 7. Display Total Revenue for Each Branch
SELECT
    B.branch_id,
    B.branch_name,
    SUM(P.amount) AS total_revenue
FROM Branches AS B
JOIN Members AS M
    ON B.branch_id = M.branch_id
JOIN Subscriptions AS S
    ON M.member_id = S.member_id
JOIN Payments AS P
    ON S.subscription_id = P.subscription_id
WHERE P.payment_status = 'Paid'
GROUP BY
    B.branch_id,
    B.branch_name;


-- 8. Display Pending Payments with Member Details
SELECT
    P.payment_id,
    M.first_name,
    M.last_name,
    P.amount,
    P.payment_method,
    P.payment_date
FROM Payments AS P
JOIN Subscriptions AS S
    ON P.subscription_id = S.subscription_id
JOIN Members AS M
    ON S.member_id = M.member_id
WHERE P.payment_status = 'Pending';


-- 9. Display Subscription Plans Ordered by Popularity
SELECT
    PL.plan_id,
    PL.plan_name,
    COUNT(S.subscription_id) AS subscription_count
FROM Plans AS PL
LEFT JOIN Subscriptions AS S
    ON PL.plan_id = S.plan_id
GROUP BY
    PL.plan_id,
    PL.plan_name
ORDER BY subscription_count DESC;


-- 10. Display Subscriptions Without Payments
SELECT
    S.subscription_id,
    M.first_name,
    M.last_name,
    S.agreed_price,
    S.starting_date
FROM Subscriptions AS S
JOIN Members AS M
    ON S.member_id = M.member_id
WHERE NOT EXISTS (
    SELECT 1
    FROM Payments AS P
    WHERE P.subscription_id = S.subscription_id
);


/*
=========================================================
   CLASSES
=========================================================
*/

-- 11. Display Available Seats in Each Scheduled Class
SELECT
    C.class_id,
    C.class_name,
    C.capacity,
    COUNT(CB.booking_id) AS number_of_members,
    C.capacity - COUNT(CB.booking_id) AS available_seats,
    CASE
        WHEN COUNT(CB.booking_id) < C.capacity
            THEN 'Available'
        ELSE 'Full'
    END AS seat_status
FROM Classes AS C
LEFT JOIN Class_Bookings AS CB
    ON C.class_id = CB.class_id
    AND CB.booking_status = 'Booked'
WHERE C.status_class = 'Scheduled'
GROUP BY
    C.class_id,
    C.class_name,
    C.capacity;


-- 12. Display Most Popular Classes
SELECT
    C.class_name,
    COUNT(CB.booking_status) AS total_bookings
FROM Classes AS C
JOIN Class_Bookings AS CB
    ON C.class_id = CB.class_id
WHERE CB.booking_status IN ('Booked', 'Attended')
GROUP BY
    C.class_id,
    C.class_name
ORDER BY total_bookings DESC;


/*
=========================================================
   EQUIPMENT
=========================================================
*/

-- 13. Display Equipment Requiring Maintenance or Damaged
SELECT
    B.branch_name,
    E.equipment_name,
    BE.quantity,
    BE.condition_status,
    BE.last_updated
FROM Branch_Equipment AS BE
JOIN Branches AS B
    ON BE.branch_id = B.branch_id
JOIN Equipments AS E
    ON BE.equipment_id = E.equipment_id
WHERE BE.condition_status IN ('Needs Maintenance', 'Damaged');


-- 14. Display Total Equipment Quantity in Each Branch
SELECT
    B.branch_id,
    B.branch_name,
    SUM(BE.quantity) AS total_equipment
FROM Branches AS B
JOIN Branch_Equipment AS BE
    ON B.branch_id = BE.branch_id
GROUP BY
    B.branch_id,
    B.branch_name;


/*
=========================================================
   ATTENDANCE
=========================================================
*/

-- 15. Display Total Attendance in Each Branch
SELECT
    B.branch_id,
    B.branch_name,
    COUNT(A.attendance_id) AS total_attendance
FROM Branches AS B
LEFT JOIN Attendance AS A
    ON B.branch_id = A.branch_id
GROUP BY
    B.branch_id,
    B.branch_name;


-- 16. Display Daily Attendance in Each Branch
SELECT
    B.branch_name,
    CAST(A.check_in AS DATE) AS attendance_date,
    COUNT(A.attendance_id) AS total_attendance
FROM Branches AS B
JOIN Attendance AS A
    ON B.branch_id = A.branch_id
GROUP BY
    B.branch_name,
    CAST(A.check_in AS DATE);
