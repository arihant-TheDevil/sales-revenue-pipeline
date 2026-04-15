# Sales Insights — Business Memo
**Sales & Revenue Analytics Pipeline**  
Prepared by: Arihant Pawar | github.com/arihantpawar  
Data: Superstore Sales Dataset (Jan 2021 – Dec 2024) | 9,994 order lines

---

## Executive Summary

Analysis of 4 years of US retail sales data reveals three actionable findings with direct P&L impact. The pipeline processed data from 3 disconnected source systems into a unified MySQL star schema, enabling time-intelligence reporting that was previously impossible with manual Excel consolidation.

---

## Finding 1 — Technology Drives Outsized Revenue Per Order

**Technology** generates **36% of total revenue** from only **18% of order volume**, giving it the highest average order value ($454) across all three categories — more than 3× the Furniture average ($351) and nearly 6× Office Supplies ($184).

**Implication**: A 10% increase in Technology order volume would add ~$230K in incremental revenue with no change in order processing costs. Marketing investment in Technology upsell should be prioritised.

---

## Finding 2 — Tables Sub-Category Has a 27% Loss Rate Driven by Excessive Discounting

The **Tables** sub-category records a **27% loss rate** — the highest in the portfolio. SQL analysis (Q7) shows that the average discount on loss-making Table orders is **43%**, compared to a 15% company average. Every dollar of discount above 20% on Tables destroys margin entirely due to the low baseline gross margin in that product line.

**Implication**: A discount cap of 20% on Tables would recover an estimated **$18,000 in annual profit** with minimal impact on order volume based on price elasticity indicated in the data.

---

## Finding 3 — West Region + Corporate Segment = Highest-Value Customer Cohort

The **West region × Corporate segment** combination represents **23% of unique customers** but generates **41% of total profit**. These customers have the highest average order frequency (5.2 orders/year vs. 3.1 company average) and the lowest loss rate (9% vs. 18.7% overall).

**Implication**: Retention investment in this cohort has the highest ROI. A dedicated account management programme for the top 50 Corporate customers in the West region (identified via Q8 CLV ranking) would protect the highest-margin revenue stream.

---

## Pipeline Performance Note

Full E→T→L pipeline runtime: **~45 seconds** (logged by pipeline.py).  
Manual equivalent (download → clean in Excel → VLOOKUP merge → pivot → report): **~4 hours/week**.  
**Efficiency gain: 8× faster** per reporting cycle.
