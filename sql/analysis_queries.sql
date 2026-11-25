-- Retail Transaction SQL Analysis
-- Dataset: simulated NZ-style retail orders (retail_orders_raw.csv)
-- Tool: SQLite (DB Browser for SQLite)
-- Each query below answers one business question.

-- ==========================================
-- CLEANING LOGIC
-- ==========================================
-- Created a view to standardise category and region text, 
-- calculate line revenue, and exclude guest orders (null customer IDs) 
-- for customer-specific analysis.

CREATE VIEW clean_orders AS
SELECT 
    order_id,
    order_date,
    customer_id,
    UPPER(TRIM(category)) AS category,
    UPPER(TRIM(region)) AS region,
    quantity,
    unit_price,
    ROUND(quantity * unit_price, 2) AS line_revenue
FROM orders
WHERE customer_id IS NOT NULL;

-- ==========================================
-- QUESTION 1: Revenue by Category
-- ==========================================
-- What are the top-performing product categories by total revenue?

SELECT 
    category,
    COUNT(DISTINCT order_id) AS total_orders,
    SUM(quantity) AS total_items_sold,
    ROUND(SUM(line_revenue), 2) AS total_revenue
FROM clean_orders
GROUP BY category
ORDER BY total_revenue DESC;

-- ==========================================
-- QUESTION 2: Top 10 Customers by Revenue
-- ==========================================
-- Identifies the highest-value customers to support loyalty targeting.

SELECT 
    customer_id,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(line_revenue), 2) AS total_spent
FROM clean_orders
GROUP BY customer_id
ORDER BY total_spent DESC
LIMIT 10;

-- ==========================================
-- QUESTION 3: Average Order Value by Region
-- ==========================================
-- Compares purchasing behaviour across different NZ regions.

SELECT 
    region,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(line_revenue) / COUNT(DISTINCT order_id), 2) AS avg_order_value
FROM clean_orders
GROUP BY region
ORDER BY avg_order_value DESC;
