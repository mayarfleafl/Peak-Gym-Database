USE uni;
GO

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
