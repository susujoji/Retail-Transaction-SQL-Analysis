"""Run the SQL analysis from Python and save the README charts.

Usage (from the repository root):
    pip install matplotlib
    python scripts/run_analysis.py

What it does:
1. Loads retail_orders_raw.csv into an in-memory SQLite table called `orders`
   (every column as TEXT, the same as the manual import steps).
2. Runs sql/analysis_queries.sql, which creates the `clean_orders` view.
3. Prints the main results and saves two charts to images/.
"""

import csv
import sqlite3
from pathlib import Path

import matplotlib

matplotlib.use("Agg")  # save files only, no window needed
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parent.parent
CSV_PATH = ROOT / "retail_orders_raw.csv"
SQL_PATH = ROOT / "sql" / "analysis_queries.sql"
IMAGES = ROOT / "images"

BLUE = "#257de0"
TEXT = "#191919"
MUTED = "#666666"
GRID = "#e6e6e6"


def load_database():
    """Load the raw CSV as text and create the clean_orders view."""
    con = sqlite3.connect(":memory:")
    with open(CSV_PATH, newline="") as f:
        rows = list(csv.reader(f))
    header, data = rows[0], rows[1:]
    columns = ", ".join(f"{name} TEXT" for name in header)
    placeholders = ", ".join("?" for _ in header)
    con.execute(f"CREATE TABLE orders ({columns})")
    con.executemany(f"INSERT INTO orders VALUES ({placeholders})", data)
    con.executescript(SQL_PATH.read_text())
    return con


def style(ax):
    """Quiet axes so the data stands out."""
    for side in ("top", "right", "left"):
        ax.spines[side].set_visible(False)
    ax.spines["bottom"].set_color(MUTED)
    ax.tick_params(colors=MUTED, length=0)
    ax.set_axisbelow(True)


def monthly_chart(con):
    rows = con.execute(
        """SELECT substr(order_date, 1, 7) AS month, SUM(line_revenue)
           FROM clean_orders GROUP BY 1 ORDER BY 1"""
    ).fetchall()
    labels = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
              "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    values = [r[1] / 1000 for r in rows]

    fig, ax = plt.subplots(figsize=(8, 4), dpi=150)
    ax.plot(labels, values, color=BLUE, linewidth=2, marker="o", markersize=5)
    style(ax)
    ax.yaxis.grid(True, color=GRID, linewidth=1)
    ax.set_ylim(0, max(values) * 1.15)
    ax.set_ylabel("Revenue (NZ$ thousands)", color=MUTED)

    # Label only the high and the low point.
    hi = values.index(max(values))
    lo = values.index(min(values))
    for i, tag, dy, va in ((hi, "High", 10, "bottom"), (lo, "Low", -12, "top")):
        ax.annotate(f"{tag}: ${values[i]:.1f}K", (i, values[i]),
                    textcoords="offset points", xytext=(0, dy),
                    ha="center", va=va, color=TEXT, fontsize=9)

    ax.set_title("Monthly revenue, 2024", loc="left", color=TEXT, fontsize=13)
    fig.text(0.01, 0.01, "Simulated data, one year only: not evidence of seasonality.",
             color=MUTED, fontsize=8)
    fig.tight_layout(rect=(0, 0.04, 1, 1))
    fig.savefig(IMAGES / "monthly_revenue.png")
    plt.close(fig)


def category_chart(con):
    rows = con.execute(
        """SELECT category,
                  100.0 * SUM(line_revenue) / SUM(SUM(line_revenue)) OVER ()
           FROM clean_orders GROUP BY category ORDER BY 2"""
    ).fetchall()
    names = [r[0].title() for r in rows]
    shares = [r[1] for r in rows]

    fig, ax = plt.subplots(figsize=(8, 3.6), dpi=150)
    bars = ax.barh(names, shares, color=BLUE, height=0.6)
    style(ax)
    ax.spines["bottom"].set_visible(False)
    ax.set_xticks([])
    ax.tick_params(axis="y", colors=TEXT)
    for bar, share in zip(bars, shares):
        ax.text(bar.get_width() + 0.4, bar.get_y() + bar.get_height() / 2,
                f"{share:.1f}%", va="center", color=TEXT, fontsize=10)
    ax.set_xlim(0, max(shares) * 1.15)

    ax.set_title("Share of total revenue by category, 2024",
                 loc="left", color=TEXT, fontsize=13)
    fig.text(0.01, 0.01, "Top three are within about 1 percentage point.",
             color=MUTED, fontsize=8)
    fig.tight_layout(rect=(0, 0.05, 1, 1))
    fig.savefig(IMAGES / "category_share.png")
    plt.close(fig)


def print_category_check(con):
    print("Average per transaction line, by category:")
    print(f"{'category':<15}{'lines':>7}{'avg revenue':>13}{'avg qty':>9}{'avg price':>11}")
    for row in con.execute(
        """SELECT category, COUNT(*), AVG(line_revenue), AVG(quantity), AVG(unit_price)
           FROM clean_orders GROUP BY category ORDER BY 3 DESC"""
    ):
        print(f"{row[0]:<15}{row[1]:>7}{row[2]:>13.2f}{row[3]:>9.2f}{row[4]:>11.2f}")


def main():
    IMAGES.mkdir(exist_ok=True)
    con = load_database()
    total, guests, first, last = con.execute(
        """SELECT COUNT(*), SUM(customer_id IS NULL), MIN(order_date), MAX(order_date)
           FROM clean_orders"""
    ).fetchone()
    print(f"Sanity check: {total} rows, {guests} guest rows, {first} to {last}\n")
    print_category_check(con)
    monthly_chart(con)
    category_chart(con)
    print(f"\nCharts saved to {IMAGES}")


if __name__ == "__main__":
    main()
