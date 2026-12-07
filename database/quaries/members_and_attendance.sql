USE uni;
GO

/*
=========================================================
   MEMBERS & ATTENDANCE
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
