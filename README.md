# Retail Transaction SQL Analysis

This project uses SQL to clean a deliberately messy dataset of simulated New Zealand retail orders and answer three core business questions around revenue drivers, customer value, and regional spending.

## The Findings
* **Top Category:** Electronics generated the highest total revenue ($193,486.70).
* **Top Region:** Auckland customers had the highest average order value ($465.94).
* **Top Customers:** The top 10 customers by spend represent a clear target for loyalty campaigns.

## Data & Tools
* **Dataset:** Simulated 2024 NZ retail orders. The raw data was intentionally injected with missing values, duplicate rows, mixed date formats, and inconsistent text casing to simulate real-world operational data.
* **Tools:** SQLite (via DB Browser for SQLite).

## Cleaning Process
Rather than altering the raw data permanently, a SQL View (`clean_orders`) was created to handle the data quality issues on the fly. The main cleaning decisions were:

1. **Guest Orders:** Filtered out records with a `NULL` customer ID (approx. 6% of the data) to ensure accurate customer-level aggregation.
2. **Inconsistent Text:** Applied `UPPER(TRIM())` to the `category` and `region` columns to merge variations (e.g., "electronics", "Electronics", and "ELECTRONICS").
3. **Calculated Metrics:** Created a `line_revenue` column (`quantity * unit_price`) to standardise revenue calculations across all queries.

## Repository Contents
* `sql/analysis_queries.sql` — Contains the view creation and all three business queries.
* `data/` — The raw dataset (kept locally to maintain repository size).

## Limitations
* **Synthetic Data:** The dataset is simulated for portfolio purposes; the findings do not reflect actual NZ retail market trends.
* **Time Window:** The data only covers the 2024 calendar year, meaning seasonal year-over-year trends cannot be analysed.
* **No Profit Margin:** The dataset contains `unit_price` but no wholesale cost, so this analysis measures revenue rather than profitability.
