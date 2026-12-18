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


--  Display Equipment Updated in the Last Year
SELECT BE.branch_id, BE.equipment_id, BE.last_updated
FROM Branch_Equipment AS BE
WHERE BE.last_updated >= '2026-01-01';

--  Display Equipment With Low Quantity (Less Than 5)
SELECT B.branch_name, E.equipment_name, BE.quantity
FROM Branch_Equipment AS BE
JOIN Branches AS B ON BE.branch_id = B.branch_id
JOIN Equipments AS E ON BE.equipment_id = E.equipment_id
WHERE BE.quantity < 5
ORDER BY BE.quantity;
