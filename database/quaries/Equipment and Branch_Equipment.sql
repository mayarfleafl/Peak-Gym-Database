USE uni
GO

--  Display Equipment Quantity in Each Branch
SELECT B.branch_name, E.equipment_name, BE.quantity
FROM Branch_Equipment AS BE
JOIN Branches AS B ON BE.branch_id = B.branch_id
JOIN Equipments AS E ON BE.equipment_id = E.equipment_id
WHERE BE.quantity > 0
ORDER BY B.branch_name;

--  Display Equipment Requiring Maintenance or Damaged
SELECT B.branch_name, E.equipment_name, BE.quantity, BE.condition_status, BE.last_updated
FROM Branch_Equipment AS BE
JOIN Branches AS B ON BE.branch_id = B.branch_id
JOIN Equipments AS E ON BE.equipment_id = E.equipment_id
WHERE BE.condition_status IN ('Needs Maintenance', 'Damaged');


--  Display Total Equipment Quantity in Each Branch
SELECT B.branch_id, B.branch_name, SUM(BE.quantity) AS total_equipment
FROM Branches AS B
JOIN Branch_Equipment AS BE ON B.branch_id = BE.branch_id
GROUP BY B.branch_id, B.branch_name;

--  Display Equipment Not Assigned to Any Branch
SELECT E.equipment_id, E.equipment_name
FROM Equipments AS E
WHERE NOT EXISTS (
    SELECT 1
    FROM Branch_Equipment AS BE
    WHERE BE.equipment_id = E.equipment_id
);
