# Python 与 SQL 核心指标对账

## 1. 对账结果

| 指标 | Python 结果 | SQL 结果 | 是否一致 | 统计口径 |
|---|---:|---:|:---:|---|
| 已送达订单量 | 96,478 单 | 96,478 单 | 是 | `order_status = 'delivered'`，按 `order_id` 去重 |
| 商品销售额 | 13,221,498.11 | 13,221,498.11 | 是 | 已送达订单的 `SUM(order_items.price)` |
| 含运费金额 | 15,419,773.75 | 15,419,773.75 | 是 | 已送达订单的 `SUM(price + freight_value)` |
| 取消率 | 0.63% | 0.63% | 是 | 625 个已取消订单 / 99,441 个全部订单 |
| 延迟率 | 8.11% | 8.11% | 是 | 7,826 个延迟订单 / 96,470 个日期完整的已送达订单 |

## 2. 结果说明

- Python 与 SQL 的五项核心指标一致，说明订单状态过滤、订单去重、金额汇总和日期空值处理口径一致。
- 商品销售额与含运费金额只统计 `delivered` 状态的订单。
- 销售额来自订单商品明细表，一个订单可能有多条商品记录，因此订单量必须使用 `COUNT(DISTINCT order_id)`。
- 取消率的分母是全部 99,441 个订单，不仅是已送达订单。
- 延迟率只统计状态为 `delivered`，且实际送达时间与预计送达时间均不为空的订单。
- 金额单位沿用原始 Olist 数据集的货币单位（巴西雷亚尔，BRL）。

## 3. SQL 对账语句

在 SQLyog 中执行以下语句，可一次得到对账所需的全部 SQL 指标：

```sql
USE olist_analysis;

-- 1. 已送达订单量、商品销售额和含运费金额
SELECT
    COUNT(DISTINCT o.order_id) AS delivered_order_count,
    ROUND(SUM(i.price), 2) AS product_revenue,
    ROUND(SUM(i.price + i.freight_value), 2) AS revenue_with_freight
FROM orders o
JOIN order_items i
    ON i.order_id = o.order_id
WHERE o.order_status = 'delivered';

-- 2. 取消率
SELECT
    COUNT(*) AS all_orders,
    SUM(order_status = 'canceled') AS canceled_orders,
    ROUND(
        SUM(order_status = 'canceled') / COUNT(*) * 100,
        2
    ) AS cancel_rate_pct
FROM orders;

-- 3. 物流延迟率
SELECT
    COUNT(*) AS eligible_orders,
    SUM(delivered_time > estimated_time) AS late_orders,
    ROUND(
        SUM(delivered_time > estimated_time) / COUNT(*) * 100,
        2
    ) AS late_rate_pct
FROM orders_analysis
WHERE order_status = 'delivered'
  AND delivered_time IS NOT NULL
  AND estimated_time IS NOT NULL;
```

SQL 核对结果应为：

```text
delivered_order_count = 96478
product_revenue       = 13221498.11
revenue_with_freight = 15419773.75

all_orders            = 99441
canceled_orders       = 625
cancel_rate_pct       = 0.63

eligible_orders       = 96470
late_orders           = 7826
late_rate_pct         = 8.11
```

## 4. Python 对账代码

下面的代码使用和 SQL 完全相同的筛选及计算口径：

```python
from pathlib import Path
import pandas as pd

# 从项目根目录运行；如果在 notebooks 中运行，改为 Path("../data/raw")
RAW = Path("data/raw")

orders = pd.read_csv(RAW / "olist_orders_dataset.csv")
items = pd.read_csv(RAW / "olist_order_items_dataset.csv")

# 转换日期字段，无法转换或原本为空的值记为 NaT
orders["delivered_time"] = pd.to_datetime(
    orders["order_delivered_customer_date"], errors="coerce"
)
orders["estimated_time"] = pd.to_datetime(
    orders["order_estimated_delivery_date"], errors="coerce"
)

# 只保留已送达订单
delivered_orders = orders[orders["order_status"] == "delivered"].copy()

# 连接已送达订单与商品明细，用于计算销售额
delivered_items = items.merge(
    delivered_orders[["order_id"]],
    on="order_id",
    how="inner",
)

delivered_order_count = delivered_orders["order_id"].nunique()
product_revenue = delivered_items["price"].sum()
revenue_with_freight = (
    delivered_items["price"] + delivered_items["freight_value"]
).sum()

# 取消率：已取消订单 / 全部订单
canceled_orders = (orders["order_status"] == "canceled").sum()
cancel_rate_pct = canceled_orders / len(orders) * 100

# 延迟率：日期完整的已送达订单中，实际送达时间晚于预计时间的比例
eligible_orders = delivered_orders[
    delivered_orders["delivered_time"].notna()
    & delivered_orders["estimated_time"].notna()
].copy()
late_orders = (
    eligible_orders["delivered_time"] > eligible_orders["estimated_time"]
).sum()
late_rate_pct = late_orders / len(eligible_orders) * 100

print(f"已送达订单量：{delivered_order_count:,}")
print(f"商品销售额：{product_revenue:,.2f}")
print(f"含运费金额：{revenue_with_freight:,.2f}")
print(f"取消率：{cancel_rate_pct:.2f}% ({canceled_orders:,}/{len(orders):,})")
print(f"延迟率：{late_rate_pct:.2f}% ({late_orders:,}/{len(eligible_orders):,})")
```

## 5. 对账结论

在相同统计口径下，Python 与 SQL 结果一致。本次对账验证了以下处理：

1. 使用 `delivered` 状态筛选有效销售订单。
2. 使用唯一订单编号统计订单量，避免商品明细的一对多关系造成重复计数。
3. 分别核算商品销售额与含运费金额。
4. 取消率使用全部订单作为分母。
5. 延迟率排除实际送达日期或预计送达日期为空的记录。
