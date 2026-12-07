USE uni;
GO

/*
=========================================================
   CLASSES & EQUIPMENT
=========================================================
*/

--  Display Available Seats in Each Scheduled Class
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

--  Display Most Popular Classes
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

--  Display Equipment Requiring Maintenance or Damaged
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

--  Display Total Equipment Quantity in Each Branch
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
