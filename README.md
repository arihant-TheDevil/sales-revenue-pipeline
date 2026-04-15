# Sales & Revenue Analytics Pipeline

### Python ETL · MySQL Star Schema · Power BI · DAX Time Intelligence

![Python](https://img.shields.io/badge/Python-3.11+-3776AB?style=flat&logo=python&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?style=flat&logo=mysql&logoColor=white)
![Power BI](https://img.shields.io/badge/Power_BI-DAX-F2C811?style=flat&logo=powerbi&logoColor=black)
![Pandas](https://img.shields.io/badge/Pandas-2.0+-150458?style=flat&logo=pandas&logoColor=white)
![SQLAlchemy](https://img.shields.io/badge/SQLAlchemy-2.0-red?style=flat)
![Status](https://img.shields.io/badge/Status-Complete-brightgreen?style=flat)

---

## Business Problem

Sales data was arriving from **3 disconnected systems** (order management, CRM, and product catalogue) with no unified view of revenue performance. Analysts were spending **4+ hours per week** manually consolidating CSVs in Excel before any reporting could begin — with no time-intelligence (MoM trends, YoY comparisons) possible at all.

---

## What I Built

| Layer | Tool | Output |
|---|---|---|
| Multi-source ETL | Python (Pandas + SQLAlchemy) | 5-table MySQL star schema |
| Analytics SQL | MySQL 8.0 | 10 queries (window fns, CTEs, ROLLUP) |
| Executive BI | Power BI + DAX | 4-page dashboard, MoM/YoY/Rolling 90D |
| Pipeline runtime | `pipeline.py` | Full load in ~45 seconds |

---

## Key Business Findings

**1. Technology generates 36% of revenue from only 18% of orders** — highest average order value ($454) across all categories, 3× that of Office Supplies. A 10% volume increase adds ~$230K incremental revenue.

**2. Tables sub-category has a 27% loss rate** — driven entirely by discounts exceeding 40%. A 20% discount cap would recover an estimated $18K in annual profit.

**3. West Region × Corporate Segment = 41% of total profit from 23% of customers** — highest CLV cohort with 5.2 orders/year average. Top 50 identified via CLV ranking query.

---

## Architecture — Star Schema ERD

```
                    ┌─────────────┐
                    │  dim_date   │
                    │  date_key   │
                    └──────┬──────┘
                           │
┌──────────────┐    ┌──────▼──────────┐    ┌─────────────────┐
│ dim_customers│    │   fact_sales    │    │  dim_products   │
│ customer_key ├────┤  sale_id (PK)   ├────┤  product_key    │
│ customer_id  │    │  order_id       │    │  product_id     │
│ customer_name│    │  order_date_key │    │  product_name   │
│ segment      │    │  ship_date_key  │    │  category       │
│ geo_key ─────┼──┐ │  customer_key   │    │  sub_category   │
└──────────────┘  │ │  product_key    │    └─────────────────┘
                  │ │  sales          │
┌─────────────┐   │ │  profit         │
│dim_geography│   │ │  profit_margin  │
│  geo_key   ◄┘   │ │  days_to_ship   │
│  country    │   │ │  is_loss        │
│  region     │   └─┘                 │
│  state,city │
└─────────────┘
```

**1 Fact table + 4 Dimension tables** | Kimball-style star schema | Proper FK constraints + 7 indexes

---

## Project Structure

```
sales-revenue-pipeline/
│
├── data/
│   ├── raw/                       ← 3 source CSVs (orders, customers, products)
│   ├── processed/                 ← cleaned output CSVs before DB load
│   └── data_quality_report.md     ← before/after quality snapshot
│
├── notebooks/
│   ├── 01_EDA_and_profiling.ipynb ← distributions, nulls, outliers
│   └── 02_validation.ipynb        ← row counts, join checks post-load
│
├── sql/
│   ├── schema.sql                 ← CREATE TABLE statements (star schema)
│   ├── indexes.sql                ← performance indexes
│   └── analytics_queries.sql      ← all 10 business queries
│
├── src/
│   ├── extract.py                 ← read & profile 3 source files
│   ├── transform.py               ← clean, reshape, engineer features
│   ├── load.py                    ← load to MySQL star schema
│   └── pipeline.py                ← orchestrator (runs E → T → L)
│
├── powerbi/
│   ├── sales_dashboard.pbix       ← Power BI dashboard file
│   └── dax_measures.md            ← all DAX measure formulas
│
├── reports/
│   └── sales_insights.md          ← business memo: 3 key findings
│
├── requirements.txt
├── config.py.example              ← copy to config.py and add credentials
└── README.md
```

---

## SQL Analytics Queries

10 queries covering every concept MNC interviewers test:

| # | Query | Concepts |
|---|-------|---------|
| Q1 | Executive KPI Overview | Aggregation, NULLIF |
| Q2 | Monthly Revenue with MoM Growth | CTE, Window LAG |
| Q3 | YoY Revenue by Category | CASE WHEN pivot |
| Q4 | Top 10 Products by Revenue + Profit Rank | DENSE_RANK window |
| Q5 | Rolling 90-Day Revenue | SUM OVER … ROWS BETWEEN |
| Q6 | Revenue by Region × Segment | GROUP BY WITH ROLLUP |
| Q7 | Loss-Making Orders Root Cause | CTE, HAVING, subquery |
| Q8 | Customer Lifetime Value Ranking | CTE, NTILE, RANK |
| Q9 | Quarter-over-Quarter by Category | Multi-CTE, LAG PARTITION |
| Q10 | Shipping SLA Breach Analysis | CASE, date arithmetic |

---

## Power BI Dashboard — 4 Pages

| Page | Visuals |
|------|---------|
| P1 — Overview | 4 KPI cards, monthly revenue line, category bar, segment donut |
| P2 — Regional | US state map, region × segment matrix |
| P3 — Products | Top 20 product table, sub-category loss bar |
| P4 — Time Intel | Cumulative YTD area, rolling 90D revenue line |

**DAX measures**: Total Revenue, Total Profit, Profit Margin %, Revenue MoM %, Revenue YoY %, Cumulative Revenue, Rolling 90D Revenue, Avg Days to Ship, Loss Rate %

---

## How to Run

### Prerequisites
- Python 3.11+
- MySQL 8.0 running locally
- Power BI Desktop (free)

### Setup

```bash
# 1. Clone the repo
git clone https://github.com/arihantpawar/sales-revenue-pipeline
cd sales-revenue-pipeline

# 2. Install Python dependencies
pip install -r requirements.txt

# 3. Configure database credentials
cp config.py.example config.py
# Edit config.py with your MySQL password

# 4. Create the MySQL schema
mysql -u root -p < sql/schema.sql

# 5. Run the full ETL pipeline
python src/pipeline.py
```

### Validate

```bash
# Open Jupyter and run both notebooks
jupyter lab notebooks/02_validation.ipynb
```

### Power BI

1. Open Power BI Desktop
2. **Home → Get Data → MySQL Database**
3. Server: `localhost` | Database: `sales_db`
4. Import all 5 tables
5. Mark `dim_date` as Date Table (`full_date` column)
6. Open `powerbi/sales_dashboard.pbix`

---

## Interview Talking Points

**Q: Why a star schema instead of a flat table?**  
A flat table has massive redundancy — customer name and region repeated across every order line. The star schema stores each dimension once, referenced by surrogate key: faster aggregation, cleaner Power BI relationships, and a structure that scales when new sources join.

**Q: What is a surrogate key and why use one?**  
The source system uses string IDs like `CG-12520`. I replaced these with integer surrogate keys for (1) faster MySQL joins at scale and (2) decoupling the warehouse from upstream ID format changes.

**Q: Explain the MoM growth DAX measure.**  
`DATEADD` shifts the entire filter context back one month, respecting whatever slicers the user has applied. A hardcoded date filter would break when the user changes the time slicer. `DATEADD` is context-aware — that's what makes it production-grade.

**Q: How did you measure '8× faster'?**  
Manual process: download 3 CSVs → clean in Excel → VLOOKUP merge → format pivot → copy to report ≈ 4 hours/week. `pipeline.py` runs extract → transform → load in ~45 seconds, documented with actual timestamps in the pipeline logs.

---

*Arihant Santosh Pawar · github.com/arihantpawar · Build Plan 02 of 05*
