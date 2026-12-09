# Retail Transaction SQL Analysis

This project uses SQL to clean a deliberately messy dataset of simulated New Zealand retail orders and answer four business questions about categories, customers, regions and monthly revenue.

## Key Decisions at a Glance

* **25 exact duplicate rows removed.** The raw table is never changed; all cleaning happens in a SQL view.
* **Three date formats unified.** I proved the `dd/mm/yyyy` format is day first instead of guessing: 437 rows have a first part above 12, and none have a second part above 12.
* **`order_id` is not trusted.** The same ID appears with different customers, dates and regions, so each row is treated as one transaction line, not one order.

## Findings

![Share of total revenue by category](images/category_share.png)

* **Categories are almost tied.** Electronics (24.6% of revenue), Home & Living (24.4%) and Sports (23.5%) are within about 1 percentage point of each other. Apparel and Toys are about 14% each. Because the gaps are small, no single category can be called the clear winner.
* **The gap to Apparel and Toys is about volume, not price.** Average spend per transaction line is similar in every category ($351 to $411). Apparel and Toys simply appear in fewer lines (about 300 each, against about 470 for the top three).
* **Customer spending is spread out.** The top 10 customers account for only 6.9% of revenue from identified customers (392 customers in total). A "top 10 loyalty" campaign would reach very little of the revenue.
* **Regions:** Hamilton ($414) and Waikato ($412) have the highest average spend per transaction line, ahead of Auckland ($397). Otago is lowest ($349). Differences between neighbouring regions are small.

![Monthly revenue in 2024](images/monthly_revenue.png)

* **Monthly revenue** is uneven, with a high in March ($80.5K) and a low in May ($55.2K). With one year of simulated data this is not evidence of seasonality.

## Data and Tools

* **Dataset:** Simulated 2024 NZ retail orders (2,025 rows). The data was created with missing customer IDs, duplicate rows, mixed date formats and inconsistent labels.
* **Tools:** SQLite (via DB Browser for SQLite), and Python (`sqlite3` and `matplotlib`) to run the same SQL and draw the charts.

## Cleaning Process

The raw table is never changed. A view (`clean_orders`) applies these steps:

1. **Duplicates:** 25 exact duplicate rows removed (2,025 down to 2,000).
2. **Guest purchases:** 120 rows (about 6%) have the text value `NA` as the customer ID. These are kept for revenue totals and excluded from customer-level analysis.
3. **Dates:** Three formats (`yyyy-mm-dd`, `dd/mm/yyyy`, `dd-Mon-yyyy`) converted to ISO dates. The slash format is day first: 437 rows have a first part above 12 and none have a second part above 12.
4. **Labels:** Text is trimmed and uppercased. `HOME AND LIVING` is merged into `HOME & LIVING`, `SPORTING GOODS` into `SPORTS`, and `WGTN` into `WELLINGTON`. These merges are judgement calls.
5. **Revenue:** `line_revenue` is `quantity * unit_price`.
6. **`order_id` is not used to count orders.** It repeats across different customers, dates and regions (583 IDs appear more than once), so each row is treated as one transaction line.

## How to Run

1. Create a table called `orders` by importing `retail_orders_raw.csv`, with every column set to TEXT.
2. Run `sql/analysis_queries.sql`. The first query is a sanity check and should return 2,000 rows, 120 guest rows, and dates from 2024-01-01 to 2024-12-31.

**Or with Python:**

```bash
pip install matplotlib
python scripts/run_analysis.py
```

This loads the CSV, runs the same SQL file, prints the results and saves the charts to `images/`.

## Repository Contents

* `sql/analysis_queries.sql` - view creation, a sanity check and four business queries.
* `scripts/run_analysis.py` - runs the SQL from Python and makes the charts.
* `images/` - the charts used in this README.
* `retail_orders_raw.csv` - the raw dataset.

## Limitations

* **Synthetic data:** The findings do not reflect real NZ retail trends.
* **One year only:** Year-over-year and seasonal patterns cannot be analysed.
* **No profit margin:** The data has prices but no costs, so this measures revenue, not profit.
* **Label merges are assumptions:** Hamilton/Waikato and Christchurch/Canterbury are kept separate, and `SPORTING GOODS` was assumed to be the same category as `SPORTS`. Different choices would change the totals.
* **Close results:** The category differences are small enough that they could change with different cleaning choices.
