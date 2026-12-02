# %% [markdown]
# # Olist E-commerce: Sales & Delivery Performance (Python EDA)
# Open this file in VS Code / Jupyter as a notebook (cells are marked with `# %%`),
# or convert it:  `jupytext --to ipynb python/01_eda_delivery_analysis.py`
#
# **Business questions**
# 1. How is revenue trending, and is growth healthy?
# 2. How often are orders late, and what drives lateness?
# 3. What does late delivery cost in customer satisfaction?

# %%
import sys
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import seaborn as sns

sns.set_theme(style="whitegrid", context="notebook")
DATA = Path(sys.argv[1]) if len(sys.argv) > 1 and not sys.argv[1].startswith("-") else Path("data/raw")
OUT = Path("images")
OUT.mkdir(exist_ok=True)


def load(name: str, **kw) -> pd.DataFrame:
    return pd.read_csv(DATA / name, **kw)


# %% [markdown]
# ## 1. Load and join

# %%
date_cols = [
    "order_purchase_timestamp", "order_approved_at", "order_delivered_carrier_date",
    "order_delivered_customer_date", "order_estimated_delivery_date",
]
orders = load("olist_orders_dataset.csv", parse_dates=date_cols)
items = load("olist_order_items_dataset.csv")
customers = load("olist_customers_dataset.csv")
reviews = load("olist_order_reviews_dataset.csv", parse_dates=["review_answer_timestamp"])
products = load("olist_products_dataset.csv")
translation = load("product_category_name_translation.csv")

# latest review per order
reviews = (reviews.sort_values("review_answer_timestamp")
                  .drop_duplicates("order_id", keep="last")[["order_id", "review_score"]])

order_totals = (items.groupby("order_id")
                     .agg(items=("order_item_id", "count"),
                          revenue=("price", "sum"),
                          freight=("freight_value", "sum"))
                     .reset_index())

df = (orders.merge(customers[["customer_id", "customer_unique_id", "customer_state"]], on="customer_id")
            .merge(order_totals, on="order_id")
            .merge(reviews, on="order_id", how="left"))
df = df[~df["order_status"].isin(["canceled", "unavailable"])].copy()

df["purchase_month"] = df["order_purchase_timestamp"].dt.to_period("M").dt.to_timestamp()
df["delivery_days"] = (df["order_delivered_customer_date"] - df["order_purchase_timestamp"]).dt.days
df["days_vs_estimate"] = (df["order_delivered_customer_date"] - df["order_estimated_delivery_date"]).dt.days
df["is_late"] = df["order_delivered_customer_date"] > df["order_estimated_delivery_date"]
delivered = df[(df["order_status"] == "delivered") & df["order_delivered_customer_date"].notna()].copy()

print(f"{len(df):,} orders analysed, {len(delivered):,} delivered with a delivery date")

# %% [markdown]
# ## 2. Data quality notes

# %%
quality = pd.DataFrame({
    "missing_pct": (df.isna().mean() * 100).round(2),
}).query("missing_pct > 0")
print(quality)
print("\nDuplicate order_ids:", df["order_id"].duplicated().sum())

# %% [markdown]
# ## 3. Revenue trend
# Olist's first and last months are partial, so trim them before reading growth.

# %%
monthly = (delivered.groupby("purchase_month")
                    .agg(orders=("order_id", "count"), revenue=("revenue", "sum"))
                    .reset_index())
monthly = monthly.iloc[1:-1]  # drop partial first/last month
monthly["mom_growth_pct"] = monthly["revenue"].pct_change() * 100

fig, ax = plt.subplots(figsize=(11, 4.5))
ax.plot(monthly["purchase_month"], monthly["revenue"] / 1e3, marker="o", color="#2563eb")
ax.set(title="Monthly revenue (delivered orders)", ylabel="Revenue (R$ thousands)", xlabel="")
fig.tight_layout()
fig.savefig(OUT / "revenue_trend.png", dpi=150)
plt.show()

# %% [markdown]
# ## 4. How late are orders, and where?

# %%
late_rate = delivered["is_late"].mean() * 100
print(f"Late delivery rate: {late_rate:.1f}%")
print(f"Median delivery time: {delivered['delivery_days'].median():.0f} days")

by_state = (delivered.groupby("customer_state")
                     .agg(orders=("order_id", "count"),
                          late_pct=("is_late", lambda s: s.mean() * 100),
                          avg_days=("delivery_days", "mean"))
                     .query("orders >= 200")
                     .sort_values("late_pct", ascending=False))

fig, ax = plt.subplots(figsize=(9, 6))
sns.barplot(data=by_state.reset_index(), y="customer_state", x="late_pct", color="#f97316", ax=ax)
ax.set(title="Late-delivery rate by customer state (states with 200+ orders)", xlabel="% late", ylabel="")
fig.tight_layout()
fig.savefig(OUT / "late_by_state.png", dpi=150)
plt.show()

# %% [markdown]
# ## 5. What late delivery costs in satisfaction

# %%
rated = delivered.dropna(subset=["review_score"]).copy()
bins = [-np.inf, -7, 0, 7, np.inf]
labels = ["7+ days early", "On time", "1-7 days late", "8+ days late"]
rated["delivery_bucket"] = pd.cut(rated["days_vs_estimate"], bins=bins, labels=labels)

impact = (rated.groupby("delivery_bucket", observed=True)
               .agg(orders=("order_id", "count"),
                    avg_score=("review_score", "mean"),
                    bad_review_pct=("review_score", lambda s: (s <= 2).mean() * 100))
               .round(2))
print(impact)

fig, ax = plt.subplots(figsize=(8, 4.5))
sns.barplot(data=impact.reset_index(), x="delivery_bucket", y="avg_score", color="#16a34a", ax=ax)
ax.set(title="Average review score by delivery performance", xlabel="", ylabel="Avg review score (1-5)", ylim=(1, 5))
fig.tight_layout()
fig.savefig(OUT / "review_vs_delivery.png", dpi=150)
plt.show()

# %% [markdown]
# ## 6. Repeat purchase behaviour

# %%
per_customer = delivered.groupby("customer_unique_id")["order_id"].nunique()
repeat_rate = (per_customer > 1).mean() * 100
print(f"Customers with 2+ orders: {repeat_rate:.1f}%")

# %% [markdown]
# ## 7. Export a tidy file for Power BI (optional alternative to the SQL views)

# %%
export_cols = ["order_id", "customer_unique_id", "customer_state", "purchase_month",
               "revenue", "freight", "delivery_days", "days_vs_estimate", "is_late", "review_score"]
Path("data/processed").mkdir(parents=True, exist_ok=True)
delivered[export_cols].to_csv("data/processed/orders_clean.csv", index=False)
print("Saved data/processed/orders_clean.csv")
