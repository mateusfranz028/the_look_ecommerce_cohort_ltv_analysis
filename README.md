# The Look E-Commerce Cohort & LTV Analysis

<img width="6150" height="3525" alt="dashboard_overview" src="https://github.com/user-attachments/assets/226880a6-19dd-457f-be98-96a28a56277a" />


## Tech Stack
* **Database:** PostgreSQL / PgAdmin4
* **Visualization:** Power BI
* **Data Source:** [Looker E-Commerce BigQuery Dataset (Kaggle)](https://www.kaggle.com/datasets/mustafakeser4/looker-ecommerce-bigquery-dataset)

## Data Modeling
* **Data Cleaning:** Filtered out `Cancelled` and `Returned` records across both `orders` and `order_items` tables to isolate realized revenue.
* **Cohort Assignment:** Truncated each user's first valid purchase timestamp to the month level and computed cohort sizes.
* **Retention & Revenue Aggregation:** Calculated the month index relative to each user's acquisition month, active user counts, retention percentages, monthly revenue, and cumulative LTV via SQL window functions.
* **Materialization:** Persisted the final output into a physical table for direct Power BI ingestion.

## Key Metrics
* `Total Customers = SUMX(VALUES('public analytics_cohort_ltv'[cohort_month]), CALCULATE(MAX('public analytics_cohort_ltv'[cohort_size])))`
  
* `Total Revenue = SUM('public analytics_cohort_ltv'[monthly_revenue])`
  
* `Average LTV = DIVIDE([Total Revenue], [Total Customers])`

## Key Findings
* **Severe Post-Purchase Churn:** Retention drops sharply after Month 0, stabilizing between **0.75% and 3.87%** in subsequent months.
* **Front-Loaded LTV:** Overall average LTV is **$122.67** with most revenue generated on the initial transaction rather than repeat purchases.
* **Retention Opportunity:** Low repeat rates within the first 30–90 days indicate a gap in post-sale CRM workflows. Implementing targeted email flows or second-purchase incentives post-delivery can increase LTV without raising Customer Acquisition Cost.

## How to Explore
* `/sql`: PostgreSQL queries for exploratory status checks, cohort indexing, and `analytics_cohort_ltv` table creation.
* `/powerbi`: Dashboard file containing the retention heatmap matrix, cumulative LTV line chart, DAX measures, and yearly slicer.
* `/images`: Dashboard screenshot.

Read the full step-by-step breakdown in my [Substack](https://mateusfranz.substack.com/p/acquisition-gets-the-glory-retention?r=3tyiz8&utm_campaign=post-expanded-share&utm_medium=web).
