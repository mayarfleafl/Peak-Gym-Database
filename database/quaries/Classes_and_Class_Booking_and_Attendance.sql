
--  Display Most Popular Classes
SELECT C.class_name, COUNT(CB.booking_status) AS total_bookings
FROM Classes AS C
JOIN Class_Bookings AS CB ON C.class_id = CB.class_id
WHERE CB.booking_status IN ('Booked', 'Attended')
GROUP BY C.class_name
ORDER BY total_bookings DESC;

--  Display Members with More Than Five Visits
SELECT M.member_id, M.first_name, M.last_name, COUNT(A.check_in) AS total_visits
FROM Members AS M
JOIN Attendance AS A ON M.member_id = A.member_id
GROUP BY M.member_id, M.first_name, M.last_name
HAVING COUNT(A.check_in) > 5;


--  Display Members Who Attended Classes
SELECT M.first_name + ' ' + M.last_name AS member_name, C.class_name, C.class_date
FROM Class_Bookings AS CB
JOIN Members AS M ON CB.member_id = M.member_id
JOIN Classes AS C ON CB.class_id = C.class_id
WHERE CB.booking_status = 'Attended';

--  Display Total Attendance in Each Branch
SELECT B.branch_id, B.branch_name, COUNT(A.attendance_id) AS total_attendance
FROM Branches AS B
LEFT JOIN Attendance AS A ON B.branch_id = A.branch_id
GROUP BY B.branch_id, B.branch_name;

