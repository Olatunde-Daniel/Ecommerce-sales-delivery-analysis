# E-commerce Sales & Delivery Performance Analysis

**Tools:** PostgreSQL · Python (pandas, seaborn) · Power BI

> **Business problem:** Olist, a Brazilian marketplace, wants to grow revenue without hurting customer experience. Where is revenue coming from, how often are deliveries late, and what do late deliveries cost in customer satisfaction?

![Dashboard](images/dashboard_overview.png)
<!-- Replace with your Power BI screenshot -->

## Key findings
<!-- Fill these in with YOUR numbers after running the analysis. Keep each one: finding → evidence → action. -->
1. **Revenue:** _e.g. Revenue grew X% between 2017 and 2018, driven by ... categories._
2. **Concentration:** _e.g. The top N categories generate X% of revenue._
3. **Delivery:** _e.g. X% of orders arrive after the estimated date; states A, B and C are worst._
4. **Customer impact:** _e.g. Orders delivered 8+ days late average a review score of X vs Y for on-time orders._
5. **Retention:** _e.g. Only X% of customers order more than once._

## Recommendations
- _Re-set delivery estimates in high-late states so promises match reality._
- _Put sellers with high late-delivery rates and low reviews on a performance plan._
- _Target one-time buyers with a second-purchase incentive._

## Approach
| Step | Where | What |
|---|---|---|
| 1. Model and load | `sql/01_schema.sql` | 8-table relational schema in PostgreSQL |
| 2. Clean and validate | `sql/02_cleaning_views.sql` | Data-quality checks and analysis-ready views |
| 3. Analyse | `sql/03_analysis_queries.sql` | Window functions (LAG, RANK, running totals), CTEs, bucketing |
| 4. Explore and visualise | `python/01_eda_delivery_analysis.py` | EDA, late-delivery drivers, review impact |
| 5. Report | `powerbi/` | 3-page dashboard, DAX measures, spec |

## SQL techniques used
CTEs · window functions (`LAG`, `RANK`, cumulative `SUM() OVER`) · `DISTINCT ON` · conditional bucketing with `CASE` · multi-table joins · views

## How to run
```bash
pip install -r requirements.txt
# download the data into data/raw/ (see data/README.md)
python python/01_eda_delivery_analysis.py data/raw
```

## Data
[Olist Brazilian E-Commerce dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce): ~100k orders, 2016 to 2018.

## Limitations
- The first and last months are partial and excluded from trend analysis.
- Review scores are self-selected, so they skew towards extremes.
- Late delivery is measured against Olist's own estimate, not against customer expectations.
