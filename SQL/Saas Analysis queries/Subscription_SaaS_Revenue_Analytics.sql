-- Task 1: Map customers, plans, subscriptions, events and invoices
------------- DATA MAPPING ------------
USE subscription_saas_analytics_v2;
SELECT
    c.customer_id,
    c.customer_name,
    c.customer_segment,
    c.country,
    s.subscription_id,
    p.plan_name,
    s.billing_frequency,
    s.billing_amount,
    s.start_date,
    s.end_date,
    s.status
FROM customers c
JOIN subscriptions s
    ON c.customer_id = s.customer_id
LEFT JOIN plans p
    ON s.plan_id = p.plan_id
ORDER BY c.customer_id;

SELECT
    s.subscription_id,
    c.customer_name,
    e.event_type,
    e.event_date,
    e.old_mrr,
    e.new_mrr,
    e.event_notes
FROM subscription_events e
JOIN subscriptions s
    ON e.subscription_id = s.subscription_id
JOIN customers c
    ON s.customer_id = c.customer_id
ORDER BY e.event_date;

SELECT
    i.invoice_id,
    i.invoice_number,
    i.invoice_date,
    i.invoice_amount,
    i.non_recurring_amount,
    i.invoice_status,
    p.payment_id,
    p.payment_date,
    p.payment_amount,
    p.payment_status
FROM invoices i
LEFT JOIN payments p
    ON i.invoice_id = p.invoice_id
ORDER BY i.invoice_id;

-- Task 2: Identify active subscriptions as of the reporting date
--------------- SUBSCRIPTION ANALYSIS ---------------
SET @report_date = '2026-10-31';

SELECT
    subscription_id,
    customer_id,
    plan_id,
    start_date,
    end_date,
    billing_frequency,
    billing_amount,
    status
FROM subscriptions
WHERE start_date <= @report_date
  AND (end_date IS NULL OR end_date > @report_date)
  AND LOWER(status) = 'active';
  
-- Task 3: Calculate Monthly Recurring Revenue (MRR) 
SET @report_date = '2026-10-31';

SELECT
    subscription_id,
    customer_id,
    billing_frequency,
    billing_amount,
    CASE
        WHEN LOWER(billing_frequency) = 'monthly'
            THEN billing_amount
        WHEN LOWER(billing_frequency) = 'annual'
            THEN billing_amount / 12
        ELSE 0
    END AS monthly_recurring_revenue
FROM subscriptions
WHERE start_date <= @report_date
  AND (end_date IS NULL OR end_date > @report_date)
  AND LOWER(status) = 'active';
-- To calculate the total MRR:
SELECT
    ROUND(SUM(
        CASE
            WHEN LOWER(billing_frequency) = 'monthly'
                THEN billing_amount
            WHEN LOWER(billing_frequency) = 'annual'
                THEN billing_amount / 12
            ELSE 0
        END
    ), 2) AS total_mrr
FROM subscriptions
WHERE start_date <= '2026-10-31'
  AND (end_date IS NULL OR end_date > '2026-10-31')
  AND LOWER(status) = 'active';
  
--  Task 4: Calculate MRR by plan and customer segment
-- MRR by plan:
SELECT
    p.plan_name,
    COUNT(s.subscription_id) AS active_subscriptions,
    ROUND(SUM(
        CASE
            WHEN LOWER(s.billing_frequency) = 'monthly'
                THEN s.billing_amount
            WHEN LOWER(s.billing_frequency) = 'annual'
                THEN s.billing_amount / 12
            ELSE 0
        END
    ), 2) AS total_mrr
FROM subscriptions s
LEFT JOIN plans p
    ON s.plan_id = p.plan_id
WHERE s.start_date <= '2026-10-31'
  AND (s.end_date IS NULL OR s.end_date > '2026-10-31')
  AND LOWER(s.status) = 'active'
GROUP BY p.plan_name
ORDER BY total_mrr DESC;

-- MRR by customer segment:
SELECT
    c.customer_segment,
    COUNT(DISTINCT s.subscription_id) AS active_subscriptions,
    ROUND(SUM(
        CASE
            WHEN LOWER(s.billing_frequency) = 'monthly'
                THEN s.billing_amount
            WHEN LOWER(s.billing_frequency) = 'annual'
                THEN s.billing_amount / 12
            ELSE 0
        END
    ), 2) AS total_mrr
FROM customers c
JOIN subscriptions s
    ON c.customer_id = s.customer_id
WHERE s.start_date <= '2026-10-31'
  AND (s.end_date IS NULL OR s.end_date > '2026-10-31')
  AND LOWER(s.status) = 'active'
GROUP BY c.customer_segment
ORDER BY total_mrr DESC;

-- Task 5: Identify new subscriptions by month
SELECT
    DATE_FORMAT(start_date, '%Y-%m') AS subscription_month,
    COUNT(*) AS new_subscriptions
FROM subscriptions
GROUP BY DATE_FORMAT(start_date, '%Y-%m')
ORDER BY subscription_month;

------------------- CHURN AND RETENATION ------------
-- Task 6: Count cancellations and calculate customer churn CANCELLATIONS BY MONTH
SELECT
    DATE_FORMAT(event_date, '%Y-%m') AS cancellation_month,
    COUNT(*) AS total_cancellations
FROM subscription_events
WHERE LOWER(event_type) = 'cancellation'
GROUP BY DATE_FORMAT(event_date, '%Y-%m')
ORDER BY cancellation_month;

WITH months AS (
    SELECT DISTINCT
        STR_TO_DATE(
            CONCAT(DATE_FORMAT(event_date, '%Y-%m'), '-01'),
            '%Y-%m-%d'
        ) AS month_start
    FROM subscription_events

    UNION

    SELECT DISTINCT
        STR_TO_DATE(
            CONCAT(DATE_FORMAT(start_date, '%Y-%m'), '-01'),
            '%Y-%m-%d'
        )
    FROM subscriptions
),
starting_customers AS (
    SELECT
        m.month_start,
        COUNT(DISTINCT s.customer_id) AS customers_at_start
    FROM months m
    LEFT JOIN subscriptions s
        ON s.start_date < m.month_start
       AND (s.end_date IS NULL OR s.end_date >= m.month_start)
    GROUP BY m.month_start
),
cancelled_customers AS (
    SELECT
        STR_TO_DATE(
            CONCAT(DATE_FORMAT(e.event_date, '%Y-%m'), '-01'),
            '%Y-%m-%d'
        ) AS month_start,
        COUNT(DISTINCT s.customer_id) AS cancelled_customers
    FROM subscription_events e
    JOIN subscriptions s
        ON e.subscription_id = s.subscription_id
    WHERE LOWER(e.event_type) = 'cancellation'
    GROUP BY month_start
)
SELECT
    sc.month_start,
    sc.customers_at_start,
    COALESCE(cc.cancelled_customers, 0) AS cancelled_customers,
    ROUND(
        100.0 * COALESCE(cc.cancelled_customers, 0)
        / NULLIF(sc.customers_at_start, 0),
        2
    ) AS churn_rate_percentage
FROM starting_customers sc
LEFT JOIN cancelled_customers cc
    ON sc.month_start = cc.month_start
ORDER BY sc.month_start;

-- Task 7: Identify upgrades and downgrades
SELECT
    event_id,
    subscription_id,
    event_date,
    event_type,
    old_plan_id,
    new_plan_id,
    old_mrr,
    new_mrr
FROM subscription_events
WHERE LOWER(event_type) IN ('upgrade', 'downgrade')
ORDER BY event_date;

-- Task 8: Calculate expansion and contraction revenue
SELECT
    DATE_FORMAT(event_date, '%Y-%m') AS event_month,

    ROUND(SUM(
        CASE
            WHEN new_mrr > old_mrr
                THEN new_mrr - old_mrr
            ELSE 0
        END
    ), 2) AS expansion_revenue,

    ROUND(SUM(
        CASE
            WHEN new_mrr < old_mrr
                THEN old_mrr - new_mrr
            ELSE 0
        END
    ), 2) AS contraction_revenue

FROM subscription_events
WHERE LOWER(event_type) IN ('upgrade', 'downgrade')
GROUP BY DATE_FORMAT(event_date, '%Y-%m')
ORDER BY event_month;

--------------- BILLING ANALYSIS -----------
-- Task 9: Compare subscription revenue with invoiced and collected amounts
SELECT
    DATE_FORMAT(i.invoice_date, '%Y-%m') AS invoice_month,
    ROUND(SUM(i.invoice_amount - i.non_recurring_amount), 2)
        AS recurring_invoiced_amount,
    ROUND(SUM(i.non_recurring_amount), 2)
        AS non_recurring_invoiced_amount,
    ROUND(SUM(i.invoice_amount), 2)
        AS total_invoiced_amount,
    ROUND(COALESCE(SUM(p.payment_amount), 0), 2)
        AS total_collected_amount
FROM invoices i
LEFT JOIN payments p
    ON i.invoice_id = p.invoice_id
   AND LOWER(p.payment_status) IN ('paid', 'success', 'completed')
GROUP BY DATE_FORMAT(i.invoice_date, '%Y-%m')
ORDER BY invoice_month;

-- Task 10: Identify customers with multiple simultaneously active subscriptions
SELECT
    c.customer_id,
    c.customer_name,
    COUNT(s.subscription_id) AS active_subscription_count
FROM customers c
JOIN subscriptions s
    ON c.customer_id = s.customer_id
WHERE s.start_date <= '2026-10-31'
  AND (s.end_date IS NULL OR s.end_date > '2026-10-31')
  AND LOWER(s.status) = 'active'
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(s.subscription_id) > 1
ORDER BY active_subscription_count DESC;

-- Task 11: Find subscriptions with missing plan references
SELECT
    s.subscription_id,
    s.customer_id,
    s.plan_id,
    s.status,
    CASE
        WHEN s.plan_id IS NULL THEN 'Plan ID is NULL'
        ELSE 'Plan ID does not exist'
    END AS missing_plan_reason
FROM subscriptions s
LEFT JOIN plans p
    ON s.plan_id = p.plan_id
WHERE p.plan_id IS NULL;


-- Task 12: Identify billing periods with gaps or overlaps
WITH billing_periods AS (
    SELECT
        invoice_id,
        subscription_id,
        service_period_start,
        service_period_end,
        LAG(service_period_end) OVER (
            PARTITION BY subscription_id
            ORDER BY service_period_start
        ) AS previous_period_end
    FROM invoices
)
SELECT
    invoice_id,
    subscription_id,
    previous_period_end,
    service_period_start,
    service_period_end,
    CASE
        WHEN previous_period_end IS NULL THEN 'First billing period'
        WHEN service_period_start > DATE_ADD(previous_period_end, INTERVAL 1 DAY)
            THEN 'Gap'
        WHEN service_period_start <= previous_period_end
            THEN 'Overlap'
        ELSE 'Continuous'
    END AS billing_period_status
FROM billing_periods
ORDER BY subscription_id, service_period_start;

-- Task 13: Compare annual-plan versus monthly-plan retention
SELECT
    billing_frequency,
    COUNT(*) AS total_subscriptions,
    SUM(
        CASE
            WHEN start_date <= '2026-10-31'
             AND (end_date IS NULL OR end_date > '2026-10-31')
             AND LOWER(status) = 'active'
            THEN 1
            ELSE 0
        END
    ) AS active_subscriptions,
    ROUND(
        100.0 * SUM(
            CASE
                WHEN start_date <= '2026-10-31'
                 AND (end_date IS NULL OR end_date > '2026-10-31')
                 AND LOWER(status) = 'active'
                THEN 1
                ELSE 0
            END
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS retention_percentage
FROM subscriptions
GROUP BY billing_frequency;

----------- REVENUE RECONCILATION ----------
-- Task 14: Reconcile MRR movements between consecutive months
WITH RECURSIVE months AS (
    SELECT DATE('2026-01-01') AS month_start

    UNION ALL

    SELECT DATE_ADD(month_start, INTERVAL 1 MONTH)
    FROM months
    WHERE month_start < '2026-10-01'
),
monthly_mrr AS (
    SELECT
        m.month_start,
        LAST_DAY(m.month_start) AS month_end,
        ROUND(SUM(
            CASE
                WHEN LOWER(s.billing_frequency) = 'monthly'
                    THEN s.billing_amount
                WHEN LOWER(s.billing_frequency) = 'annual'
                    THEN s.billing_amount / 12
                ELSE 0
            END
        ), 2) AS mrr
    FROM months m
    LEFT JOIN subscriptions s
        ON s.start_date <= LAST_DAY(m.month_start)
       AND (s.end_date IS NULL OR s.end_date > LAST_DAY(m.month_start))
       AND LOWER(s.status) = 'active'
    GROUP BY m.month_start
),
mrr_comparison AS (
    SELECT
        month_start,
        month_end,
        COALESCE(mrr, 0) AS current_mrr,
        LAG(COALESCE(mrr, 0)) OVER (
            ORDER BY month_start
        ) AS previous_mrr
    FROM monthly_mrr
)
SELECT
    DATE_FORMAT(month_start, '%Y-%m') AS reporting_month,
    current_mrr,
    previous_mrr,
    ROUND(current_mrr - COALESCE(previous_mrr, 0), 2)
        AS mrr_change
FROM mrr_comparison
ORDER BY month_start;

-- Task 15: Build a monthly subscription performance dataset
WITH RECURSIVE months AS (
    SELECT DATE('2026-01-01') AS month_start

    UNION ALL

    SELECT DATE_ADD(month_start, INTERVAL 1 MONTH)
    FROM months
    WHERE month_start < '2026-10-01'
),
monthly_summary AS (
    SELECT
        m.month_start,

        COUNT(DISTINCT CASE
            WHEN s.start_date <= LAST_DAY(m.month_start)
             AND (s.end_date IS NULL OR s.end_date > LAST_DAY(m.month_start))
             AND LOWER(s.status) = 'active'
            THEN s.subscription_id
        END) AS active_subscriptions,

        COUNT(DISTINCT CASE
            WHEN DATE_FORMAT(s.start_date, '%Y-%m')
                 = DATE_FORMAT(m.month_start, '%Y-%m')
            THEN s.subscription_id
        END) AS new_subscriptions

    FROM months m
    LEFT JOIN subscriptions s
        ON s.start_date <= LAST_DAY(m.month_start)
    GROUP BY m.month_start
),
monthly_revenue AS (
    SELECT
        m.month_start,
        ROUND(SUM(
            CASE
                WHEN LOWER(s.billing_frequency) = 'monthly'
                    THEN s.billing_amount
                WHEN LOWER(s.billing_frequency) = 'annual'
                    THEN s.billing_amount / 12
                ELSE 0
            END
        ), 2) AS mrr
    FROM months m
    LEFT JOIN subscriptions s
        ON s.start_date <= LAST_DAY(m.month_start)
       AND (s.end_date IS NULL OR s.end_date > LAST_DAY(m.month_start))
       AND LOWER(s.status) = 'active'
    GROUP BY m.month_start
)
SELECT
    DATE_FORMAT(ms.month_start, '%Y-%m') AS reporting_month,
    ms.active_subscriptions,
    ms.new_subscriptions,
    COALESCE(mr.mrr, 0) AS monthly_recurring_revenue
FROM monthly_summary ms
JOIN monthly_revenue mr
    ON ms.month_start = mr.month_start
ORDER BY ms.month_start;

------------ Dashboard queries-------------------- 
-- Dashboard Query 1: KPI cards
SELECT
    COUNT(DISTINCT s.customer_id) AS active_customers,
    COUNT(s.subscription_id) AS active_subscriptions,

    ROUND(SUM(
        CASE
            WHEN LOWER(s.billing_frequency) = 'monthly'
                THEN s.billing_amount
            WHEN LOWER(s.billing_frequency) = 'annual'
                THEN s.billing_amount / 12
            ELSE 0
        END
    ), 2) AS total_mrr,

    ROUND(
        SUM(
            CASE
                WHEN LOWER(s.billing_frequency) = 'monthly'
                    THEN s.billing_amount
                WHEN LOWER(s.billing_frequency) = 'annual'
                    THEN s.billing_amount / 12
                ELSE 0
            END
        ) / NULLIF(COUNT(DISTINCT s.customer_id), 0),
        2
    ) AS average_revenue_per_account

FROM subscriptions s
WHERE s.start_date <= '2026-10-31'
  AND (s.end_date IS NULL OR s.end_date > '2026-10-31')
  AND LOWER(s.status) = 'active';
  
-- Dashboard Query 2: Monthly MRR trend
WITH RECURSIVE months AS (
    SELECT DATE('2026-01-01') AS month_start

    UNION ALL

    SELECT DATE_ADD(month_start, INTERVAL 1 MONTH)
    FROM months
    WHERE month_start < '2026-10-01'
)
SELECT
    DATE_FORMAT(m.month_start, '%Y-%m') AS reporting_month,
    ROUND(SUM(
        CASE
            WHEN LOWER(s.billing_frequency) = 'monthly'
                THEN s.billing_amount
            WHEN LOWER(s.billing_frequency) = 'annual'
                THEN s.billing_amount / 12
            ELSE 0
        END
    ), 2) AS monthly_recurring_revenue
FROM months m
LEFT JOIN subscriptions s
    ON s.start_date <= LAST_DAY(m.month_start)
   AND (s.end_date IS NULL OR s.end_date > LAST_DAY(m.month_start))
   AND LOWER(s.status) = 'active'
GROUP BY m.month_start
ORDER BY m.month_start;

-- Dashboard Query 3: MRR by plan
SELECT
    p.plan_name,
    ROUND(SUM(
        CASE
            WHEN LOWER(s.billing_frequency) = 'monthly'
                THEN s.billing_amount
            WHEN LOWER(s.billing_frequency) = 'annual'
                THEN s.billing_amount / 12
            ELSE 0
        END
    ), 2) AS total_mrr
FROM subscriptions s
JOIN plans p
    ON s.plan_id = p.plan_id
WHERE s.start_date <= '2026-10-31'
  AND (s.end_date IS NULL OR s.end_date > '2026-10-31')
  AND LOWER(s.status) = 'active'
GROUP BY p.plan_name
ORDER BY total_mrr DESC;

-- Dashboard Query 4: MRR by customer segment
SELECT
    c.customer_segment,
    ROUND(SUM(
        CASE
            WHEN LOWER(s.billing_frequency) = 'monthly'
                THEN s.billing_amount
            WHEN LOWER(s.billing_frequency) = 'annual'
                THEN s.billing_amount / 12
            ELSE 0
        END
    ), 2) AS total_mrr
FROM customers c
JOIN subscriptions s
    ON c.customer_id = s.customer_id
WHERE s.start_date <= '2026-10-31'
  AND (s.end_date IS NULL OR s.end_date > '2026-10-31')
  AND LOWER(s.status) = 'active'
GROUP BY c.customer_segment
ORDER BY total_mrr DESC;

-- Dashboard Query 5: New subscriptions by month
SELECT
    DATE_FORMAT(start_date, '%Y-%m') AS reporting_month,
    COUNT(*) AS new_subscriptions
FROM subscriptions
GROUP BY DATE_FORMAT(start_date, '%Y-%m')
ORDER BY reporting_month;

-- Dashboard Query 6: Monthly cancellations
SELECT
    DATE_FORMAT(event_date, '%Y-%m') AS reporting_month,
    COUNT(*) AS cancellations
FROM subscription_events
WHERE LOWER(event_type) = 'cancellation'
GROUP BY DATE_FORMAT(event_date, '%Y-%m')
ORDER BY reporting_month;

-- Dashboard Query 7: Monthly expansion and contraction revenue
SELECT
    DATE_FORMAT(event_date, '%Y-%m') AS reporting_month,

    ROUND(SUM(
        CASE WHEN new_mrr > old_mrr
        THEN new_mrr - old_mrr ELSE 0 END
    ), 2) AS expansion_revenue,

    ROUND(SUM(
        CASE WHEN new_mrr < old_mrr
        THEN old_mrr - new_mrr ELSE 0 END
    ), 2) AS contraction_revenue

FROM subscription_events
WHERE LOWER(event_type) IN ('upgrade', 'downgrade')
GROUP BY DATE_FORMAT(event_date, '%Y-%m')
ORDER BY reporting_month;

-- Dashboard Query 8: Invoiced versus collected revenue
WITH payment_totals AS (
    SELECT
        invoice_id,
        SUM(
            CASE
                WHEN LOWER(payment_status) IN ('paid', 'success', 'completed')
                THEN payment_amount
                ELSE 0
            END
        ) AS collected_amount
    FROM payments
    GROUP BY invoice_id
)
SELECT
    DATE_FORMAT(i.invoice_date, '%Y-%m') AS reporting_month,
    ROUND(SUM(i.invoice_amount), 2) AS total_invoiced,
    ROUND(SUM(i.invoice_amount - i.non_recurring_amount), 2)
        AS recurring_invoiced,
    ROUND(SUM(COALESCE(pt.collected_amount, 0)), 2)
        AS collected_amount
FROM invoices i
LEFT JOIN payment_totals pt
    ON i.invoice_id = pt.invoice_id
GROUP BY DATE_FORMAT(i.invoice_date, '%Y-%m')
ORDER BY reporting_month;

-- Dashboard Query 9: Billing frequency comparison
SELECT
    billing_frequency,
    COUNT(*) AS total_subscriptions,
    ROUND(SUM(
        CASE
            WHEN LOWER(billing_frequency) = 'monthly'
                THEN billing_amount
            WHEN LOWER(billing_frequency) = 'annual'
                THEN billing_amount / 12
            ELSE 0
        END
    ), 2) AS normalized_mrr
FROM subscriptions
WHERE start_date <= '2026-10-31'
  AND (end_date IS NULL OR end_date > '2026-10-31')
  AND LOWER(status) = 'active'
GROUP BY billing_frequency;

-- Dashboard Query 10: Outstanding invoice amounts
WITH payment_totals AS (
    SELECT
        invoice_id,
        SUM(
            CASE
                WHEN LOWER(payment_status) IN ('paid', 'success', 'completed')
                THEN payment_amount
                ELSE 0
            END
        ) AS collected_amount
    FROM payments
    GROUP BY invoice_id
)
SELECT
    i.invoice_id,
    i.invoice_number,
    i.invoice_date,
    i.due_date,
    i.invoice_amount,
    COALESCE(pt.collected_amount, 0) AS collected_amount,
    ROUND(
        i.invoice_amount - COALESCE(pt.collected_amount, 0),
        2
    ) AS outstanding_amount
FROM invoices i
LEFT JOIN payment_totals pt
    ON i.invoice_id = pt.invoice_id
WHERE i.invoice_amount > COALESCE(pt.collected_amount, 0)
ORDER BY i.due_date;





