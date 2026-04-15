# Data Quality Report
**Sales & Revenue Analytics Pipeline**  
Arihant Pawar | github.com/arihantpawar

---

## Before ETL — Raw Data Issues

### orders.csv (9,994 rows × 10 columns)

| Issue | Column | Count | Action Taken |
|-------|--------|-------|--------------|
| No nulls found | All | 0 | N/A |
| Date stored as string | Order Date, Ship Date | 9,994 | Parsed to `datetime64` |
| No unit price field | — | — | Derived: `Sales / Quantity` |
| No profit margin field | — | — | Derived: `Profit / Sales` |
| No days-to-ship field | — | — | Derived: `Ship Date - Order Date` |
| Discount as decimal fraction | Discount | 9,994 | Kept as-is (0.0–0.8 range) |

### customers.csv (793 rows × 8 columns)

| Issue | Column | Count | Action Taken |
|-------|--------|-------|--------------|
| No nulls found | All | 0 | N/A |
| Postal Code as integer | Postal Code | 793 | Cast to VARCHAR for leading zeros |
| Customer data denormalized in orders | — | 9,994 raw rows | De-duplicated to 793 unique customers |

### products.csv (1,862 rows × 4 columns)

| Issue | Column | Count | Action Taken |
|-------|--------|-------|--------------|
| No nulls found | All | 0 | N/A |
| Sub-Category uses hyphen | Sub-Category | — | Renamed to `sub_category` (snake_case) |
| Product names contain special chars | Product Name | — | Stored as-is, FULLTEXT index applied |

---

## After ETL — Cleaned Output

### dim_date
- **Rows**: ~1,461 (all dates in range Jan 2021 – Dec 2024)
- **No nulls**
- All calendar attributes derived from `full_date`
- `fiscal_quarter` format: `FY24-Q3`

### dim_geography
- **Rows**: ~531 unique city/state/postal combinations
- De-duplicated from customer records
- `UNIQUE KEY` enforced on `(country, state, city, postal_code)`

### dim_customers
- **Rows**: 793 unique customers
- Joined with geo dimension via `geo_key` surrogate key
- Integer surrogate key replaces string `Customer ID` for faster joins

### dim_products
- **Rows**: 1,862 unique products
- Integer surrogate key replaces string `Product ID`
- `FULLTEXT` index on `product_name` for search performance

### fact_sales
- **Rows**: 9,994 order line items
- **Nulls**: 0 in key measures (sales, profit, quantity)
- `profit_margin` clipped to `[-5, 5]` range to remove data anomalies
- `is_loss` flag: marks 1,871 rows (18.7%) with negative profit

---

## Key Data Quality Findings

> **Finding 1**: Tables sub-category has a 27% loss rate — all driven by discount > 40%.  
> Action: Flag in Power BI with conditional formatting.

> **Finding 2**: 18.7% of all order lines are loss-making — primarily Furniture category.  
> Action: Analysed via Q7 (CTE + HAVING) in analytics_queries.sql.

> **Finding 3**: No missing date keys — all order and ship dates map successfully to dim_date.  
> Validated: 0 orphan date keys in 02_validation.ipynb.
