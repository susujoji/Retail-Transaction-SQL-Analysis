-- Retail Transaction SQL Analysis (revised)
-- Dataset: simulated NZ-style retail orders (retail_orders_raw.csv, 2,025 rows)
-- Tool: SQLite
-- Import note: import the CSV into a table called `orders` with every column
-- as TEXT. The view below converts types and handles 'NA' itself, so it does
-- not matter how your tool treats 'NA' on import.

-- ==========================================
-- CLEANING LOGIC
-- ==========================================
-- Decisions (document these in the README):
--  1. Exact duplicate rows are removed (25 found).
--  2. order_id is NOT unique per order: the same id appears with different
--     customers, dates and regions. Each row is therefore treated as one
--     transaction line, and order_id is not used for counting orders.
--  3. 'NA' customer ids are guest purchases (120 rows, about 6%). They stay in
--     for revenue totals and are excluded from customer-level analysis.
--  4. Dates come in three formats (yyyy-mm-dd, dd/mm/yyyy, dd-Mon-yyyy).
--     The slash format is day first: 437 rows have a first part above 12 and
--     none have a second part above 12.
--  5. Category and region labels are merged. These are judgement calls:
--     HOME AND LIVING -> HOME & LIVING, SPORTING GOODS -> SPORTS, WGTN -> WELLINGTON.
--     HAMILTON/WAIKATO and CHRISTCHURCH/CANTERBURY are left separate because a
--     city and its region may be recorded on purpose. Check this with the
--     data owner if you can.

DROP VIEW IF EXISTS clean_orders;

CREATE VIEW clean_orders AS
WITH deduped AS (
    SELECT DISTINCT * FROM orders
),
standardised AS (
    SELECT
        order_id,
        CASE
            WHEN order_date LIKE '____-__-__' THEN order_date
            WHEN order_date LIKE '__/__/____'
                THEN substr(order_date, 7, 4) || '-' || substr(order_date, 4, 2) || '-' || substr(order_date, 1, 2)
            ELSE substr(order_date, -4) || '-' ||
                 CASE substr(order_date, 4, 3)
                     WHEN 'Jan' THEN '01' WHEN 'Feb' THEN '02' WHEN 'Mar' THEN '03'
                     WHEN 'Apr' THEN '04' WHEN 'May' THEN '05' WHEN 'Jun' THEN '06'
                     WHEN 'Jul' THEN '07' WHEN 'Aug' THEN '08' WHEN 'Sep' THEN '09'
                     WHEN 'Oct' THEN '10' WHEN 'Nov' THEN '11' WHEN 'Dec' THEN '12'
                 END || '-' || substr(order_date, 1, 2)
        END AS order_date,
        NULLIF(NULLIF(TRIM(customer_id), ''), 'NA') AS customer_id,
        CASE UPPER(TRIM(category))
            WHEN 'HOME AND LIVING' THEN 'HOME & LIVING'
            WHEN 'SPORTING GOODS'  THEN 'SPORTS'
            ELSE UPPER(TRIM(category))
        END AS category,
        CASE UPPER(TRIM(region))
            WHEN 'WGTN' THEN 'WELLINGTON'
            ELSE UPPER(TRIM(region))
        END AS region,
        CAST(quantity AS INTEGER) AS quantity,
        CAST(unit_price AS REAL)  AS unit_price
    FROM deduped
)
SELECT *, ROUND(quantity * unit_price, 2) AS line_revenue
FROM standardised;

-- ==========================================
-- SANITY CHECKS (run these first)
-- ==========================================
-- Expect 2000 rows, 120 guests, dates all in 2024.
SELECT COUNT(*) AS rows_kept,
       SUM(customer_id IS NULL) AS guest_rows,
       MIN(order_date) AS first_date,
       MAX(order_date) AS last_date
FROM clean_orders;

-- ==========================================
-- QUESTION 1: Revenue by category
-- ==========================================
-- The top three categories are close, so report the gaps, not just the winner.
SELECT
    category,
    COUNT(*) AS transaction_lines,
    SUM(quantity) AS items_sold,
    ROUND(SUM(line_revenue), 2) AS total_revenue,
    ROUND(100.0 * SUM(line_revenue) / SUM(SUM(line_revenue)) OVER (), 1) AS pct_of_revenue
FROM clean_orders
GROUP BY category
ORDER BY total_revenue DESC;

-- Check: is the gap between the top three and Apparel/Toys about how much
-- people spend, or about how often each category is bought?
-- Average spend per line is similar everywhere ($351-$411), but Apparel and
-- Toys have about 300 lines each against about 470 for the top three.
-- So the gap is mostly volume (how often), not price.
SELECT
    category,
    COUNT(*) AS transaction_lines,
    ROUND(AVG(line_revenue), 2) AS avg_line_revenue,
    ROUND(AVG(quantity), 2) AS avg_quantity,
    ROUND(AVG(unit_price), 2) AS avg_unit_price
FROM clean_orders
GROUP BY category
ORDER BY avg_line_revenue DESC;

-- ==========================================
-- QUESTION 2: Are a few customers driving revenue?
-- ==========================================
-- Top 10 customers, with their share of all customer revenue.
WITH customer_totals AS (
    SELECT customer_id, COUNT(*) AS transaction_lines, SUM(line_revenue) AS spent
    FROM clean_orders
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
)
SELECT
    customer_id,
    transaction_lines,
    ROUND(spent, 2) AS total_spent,
    ROUND(100.0 * spent / SUM(spent) OVER (), 2) AS pct_of_customer_revenue
FROM customer_totals
ORDER BY spent DESC
LIMIT 10;

-- Combined share of the top 10 customers (about 7% in this data, so
-- spending is spread out and a top-10 loyalty target is a weak case).
WITH customer_totals AS (
    SELECT customer_id, SUM(line_revenue) AS spent
    FROM clean_orders
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),
ranked AS (
    SELECT spent,
           ROW_NUMBER() OVER (ORDER BY spent DESC) AS rn,
           SUM(spent) OVER () AS total
    FROM customer_totals
)
SELECT ROUND(100.0 * SUM(CASE WHEN rn <= 10 THEN spent END) / MAX(total), 1) AS top10_share_pct,
       COUNT(*) AS customers
FROM ranked;

-- ==========================================
-- QUESTION 3: Average spend per transaction line by region
-- ==========================================
SELECT
    region,
    COUNT(*) AS transaction_lines,
    ROUND(AVG(line_revenue), 2) AS avg_line_revenue
FROM clean_orders
GROUP BY region
ORDER BY avg_line_revenue DESC;

-- ==========================================
-- QUESTION 4: Monthly revenue trend
-- ==========================================
WITH monthly AS (
    SELECT substr(order_date, 1, 7) AS month, SUM(line_revenue) AS revenue
    FROM clean_orders
    GROUP BY 1
)
SELECT
    month,
    ROUND(revenue, 0) AS revenue,
    ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY month))
          / LAG(revenue) OVER (ORDER BY month), 1) AS pct_change_vs_prev_month
FROM monthly
ORDER BY month;
