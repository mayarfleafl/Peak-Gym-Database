USE uni;
GO

/*
=========================================================
   BRANCHES & TRAINERS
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
