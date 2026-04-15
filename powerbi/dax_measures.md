# Power BI DAX Measures Reference
**Sales & Revenue Analytics Pipeline**  
Arihant Pawar | github.com/arihantpawar

---

## Setup Instructions

1. Connect Power BI Desktop → **Home → Get Data → MySQL Database**
2. Server: `localhost` | Database: `sales_db`
3. Import all 5 tables
4. In **Model view**, verify relationships match the star schema:
   - `fact_sales[order_date_key]` → `dim_date[date_key]` (Many-to-One)
   - `fact_sales[customer_key]` → `dim_customers[customer_key]` (Many-to-One)
   - `fact_sales[product_key]` → `dim_products[product_key]` (Many-to-One)
   - `dim_customers[geo_key]` → `dim_geography[geo_key]` (Many-to-One)
5. Mark `dim_date` as a **Date Table** → right-click → Mark as date table → `full_date`

---

## Core DAX Measures

Create all measures in a dedicated **Measures** table before building visuals.

### Revenue & Profit

```dax
Total Revenue =
    ROUND(SUM(fact_sales[sales]), 2)

Total Profit =
    ROUND(SUM(fact_sales[profit]), 2)

Profit Margin % =
    DIVIDE([Total Profit], [Total Revenue], 0) * 100
```

### Time Intelligence
*(Requires dim_date marked as Date Table)*

```dax
Revenue MoM % =
    VAR current_rev  = [Total Revenue]
    VAR prev_rev = CALCULATE([Total Revenue],
                      DATEADD(dim_date[full_date], -1, MONTH))
    RETURN DIVIDE(current_rev - prev_rev, prev_rev, 0) * 100

Revenue YoY % =
    VAR current_rev  = [Total Revenue]
    VAR prev_rev = CALCULATE([Total Revenue],
                      SAMEPERIODLASTYEAR(dim_date[full_date]))
    RETURN DIVIDE(current_rev - prev_rev, prev_rev, 0) * 100

Cumulative Revenue =
    CALCULATE([Total Revenue],
        DATESYTD(dim_date[full_date]))

Rolling 90D Revenue =
    CALCULATE([Total Revenue],
        DATESINPERIOD(dim_date[full_date],
            LASTDATE(dim_date[full_date]), -90, DAY))
```

### Operations

```dax
Avg Days to Ship =
    AVERAGE(fact_sales[days_to_ship])

Loss Orders =
    CALCULATE(COUNTROWS(fact_sales), fact_sales[is_loss] = 1)

Loss Rate % =
    DIVIDE([Loss Orders], COUNTROWS(fact_sales), 0) * 100
```

---

## Dashboard Page Layout

### Page 1 — Executive Overview
| Visual | Field | Measure |
|--------|-------|---------|
| 4× KPI Cards (row 1) | — | Total Revenue · Total Profit · Margin % · Avg Ship Days |
| Line chart — Revenue trend | `dim_date[month_name]` | Total Revenue + MoM % (tooltip) |
| Clustered bar — Revenue by Category | `dim_products[category]` | Total Revenue, Total Profit |
| Donut — Revenue by Segment | `dim_customers[segment]` | Total Revenue |

### Page 2 — Regional Analysis
| Visual | Field | Measure |
|--------|-------|---------|
| Map — Revenue by State | `dim_geography[state]` | Total Revenue (bubble size) |
| Matrix — Region × Segment | Rows: region / Cols: segment | Total Revenue, Profit Margin % |

### Page 3 — Product Performance
| Visual | Field | Measure |
|--------|-------|---------|
| Table — Top 20 Products | `dim_products[product_name]` | Revenue, Profit, Margin %, Orders |
| Bar — Sub-Category Loss Rate | `dim_products[sub_category]` | Loss Rate %, Loss Orders |

### Page 4 — Time Intelligence
| Visual | Field | Measure |
|--------|-------|---------|
| Area chart — Cumulative YTD | `dim_date[full_date]` | Cumulative Revenue + YoY % card |
| Line — Rolling 90-Day Revenue | `dim_date[full_date]` | Rolling 90D Revenue |
