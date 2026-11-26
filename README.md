# SQL Retail Performance Analytics

**Business analytics in PostgreSQL for a multi-country bike retailer: data-quality checks, KPIs, growth trends, product and customer performance, RFM segmentation, cohort retention, and BI-ready reporting views.**

## Business problem

A bike and accessories retailer sells to customers in six countries. Its sales sit in a small star-schema warehouse. Management wants answers it can act on:

- Can the data be trusted?
- How big is the business, and is it growing?
- Which categories and products earn the money, and which never sell?
- Who are the best customers, how concentrated is revenue, and do customers come back?
- Can analysts get one clean table per customer and per product for dashboards?

## Data model

```
             retail.dim_customers (18,484)
                     │ customer_key
                     ▼
retail.dim_products ──► retail.fact_sales (60,398 order lines)
  (295) product_key      order_number, order_date, sales_amount, quantity, price
```

The data is a fictional bike retailer derived from Microsoft's AdventureWorks sample. It comes under the MIT License from [DataWithBaraa/sql-data-analytics-project](https://github.com/DataWithBaraa/sql-data-analytics-project). Details and checksums are in [data/README.md](data/README.md).

## Tech stack

PostgreSQL 16 · SQL · Docker / Docker Compose · VS Code with the PostgreSQL extension · Bash (`psql` runner)

## Analysis scripts

| # | Script | Business question | SQL concepts used |
|--:|:--|:--|:--|
| setup | `sql/setup/01_schema.sql`, `02_load_data.sql` | Build the warehouse | `CREATE TABLE`, primary and foreign keys, `\copy`, indexes |
| 01 | `01_data_quality.sql` | Can we trust the data? | `COUNT(*)` vs `COUNT(col)`, `FILTER`, `LEFT JOIN … IS NULL` (orphans), `GROUP BY … HAVING` (duplicates), `UNION ALL` |
| 02 | `02_business_kpis.sql` | How big is the business? | Aggregates, `COUNT(DISTINCT)`, CTE, scalar subqueries |
| 03 | `03_sales_trends.sql` | Is revenue growing? | `DATE_TRUNC`, `EXTRACT`, `LAG()` for YoY and MoM, moving average with `ROWS BETWEEN`, running total with `PARTITION BY`, named `WINDOW` |
| 04 | `04_product_performance.sql` | What sells and what earns? | `INNER JOIN`, `HAVING`, `SUM() OVER ()` share of total, `DENSE_RANK() OVER (PARTITION BY)` top 3 per category, `NOT EXISTS`, `CASE` tiers |
| 05 | `05_customer_analysis.sql` | Who buys, and how concentrated is revenue? | `LEFT JOIN`, `CASE` age bands with `AGE()`, `HAVING`, **correlated subquery**, `NTILE(10)` Pareto with cumulative window sum |
| 06 | `06_rfm_segmentation.sql` | Which customers to reward or win back? | Chained CTEs, `NTILE(5)` scoring, `CASE` rules |
| 07 | `07_cohort_retention.sql` | Do customers come back? | `MIN() OVER (PARTITION BY)`, date arithmetic, conditional aggregation with `FILTER` |
| 08 | `08_reporting_views.sql` | One clean table per customer and per product | `CREATE VIEW`, CTEs, `LEFT JOIN`, `COALESCE`, `NULLIF` |

Every script's output from the verified run is saved in [`results/`](results/).

## Key findings (verified on 2026-11-26)

| KPI | Value |
|:--|--:|
| Revenue | $29,356,250 |
| Orders / average order value | 27,659 / $1,061.36 |
| Units sold | 60,423 |
| Customers who bought / products sold | 18,484 / 130 of 295 |

- **Data quality:** there are no orphan keys, no duplicate customers, and every sales line equals quantity × price. There are 19 sales with no order date, 17 customers with no birthdate, 337 with an unknown country, and 7 products with no category. Scripts handle these explicitly.
- **Growth:** revenue grew 180% in 2013 ($16.3M, against $5.8M in 2012), and buying customers rose from 3,255 to 17,427. 2010 and 2014 contain only one month each.
- **Bikes are 96.5% of revenue** ($28.3M) at an estimated 39% gross margin. Accessories are only 2.4% of revenue but have the highest estimated margin (63%).
- **Concentration:** 16 "star" products (≥ $500k each) bring $16.9M, or 57% of revenue. **165 of 295 catalogue products never sold**, including all 127 components.
- **Customers:** the US has the most customers (7,482), but **Australia brings almost the same revenue** ($9.06M vs $9.16M) with about twice the revenue per customer ($2,523 vs $1,225).
- **Pareto:** the top 10% of customers bring 40% of revenue, and the top 30% bring 83%.
- **RFM:** "Loyal" (4,531) and "Champions" (2,109) customers together bring 82% of revenue. 824 high-value customers are "at risk" (no order in about a year).
- **Retention:** 2011–2012 customers mostly came back later (80–98% returned eventually, usually 1–2 years on). 2013 cohorts show lower return rates partly because the data ends in January 2014.

### Recommendations

1. Keep bike availability and pricing tight, since bikes are 96% of revenue. Use high-margin accessories as add-ons to every bike sale.
2. Clean up the catalogue: 165 products, including every component, have never sold.
3. Prioritise Australia: it has the highest revenue per customer and nearly matches the US with half the customers.
4. Run a win-back campaign for the 824 high-value at-risk customers before they lapse.
5. Connect `reporting.customer_360` and `reporting.product_performance` to Power BI or Tableau for ongoing tracking.

## Run it on a Mac with VS Code

**You need:** [Docker Desktop](https://www.docker.com/products/docker-desktop/) (running) and VS Code. PostgreSQL runs natively on both Apple Silicon and Intel Macs.

```bash
git clone https://github.com/wesley-2329/sql-retail-performance-analytics.git
cd sql-retail-performance-analytics
docker compose up -d          # first start creates the schema and loads the CSVs (about 20 seconds)
bash scripts/run_all.sh       # runs scripts 01-08 and saves output to results/
code .
```

**Query from VS Code:**
1. Install the suggested **PostgreSQL** extension (by Microsoft).
2. Open the PostgreSQL panel → **Add Connection**: host `localhost`, port `5432`, database `retail_analytics`, user `analyst`, password `analyst`. This password is a local-only default for this throwaway container. To change it, copy `.env.example` to `.env` before the first start.
3. Open any file in `sql/analysis/`, select a query and run it.

**Without VS Code:** `docker exec -it retail-analytics-db psql -U analyst -d retail_analytics`

**Stop / reset:** `docker compose down` stops the database. `docker compose down -v` also deletes its data, so the next start reloads it from the CSVs.

## Project structure

```
sql-retail-performance-analytics/
├── data/                      3 CSV files + their licence and source notes
├── sql/
│   ├── setup/                 schema + data load (run automatically by Docker)
│   └── analysis/              01-08 analysis scripts
├── results/                   saved output of every analysis script
├── scripts/run_all.sh         runs all analysis scripts
├── docker-compose.yml         PostgreSQL 16
├── .env.example
├── LICENSE                    MIT (code)
└── NOTICE.md                  data licence notice
```

## Acknowledgements

- Data: [DataWithBaraa/sql-data-analytics-project](https://github.com/DataWithBaraa/sql-data-analytics-project), © 2025 Baraa Khatib Salkini, MIT License. It is derived from Microsoft's AdventureWorks sample.
- The analysis themes (exploration, ranking, trends, segmentation, reports) were inspired by the same project's course material. All SQL here is written independently for PostgreSQL and is not copied from it.

## License

Code: [MIT](LICENSE) © 2026 wesley-2329. Data: MIT © 2025 Baraa Khatib Salkini.
