"""Build the offline Olist dashboard from the project's existing CSV inputs."""
import csv
import json
from collections import defaultdict
from decimal import Decimal
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DASH = ROOT / "dashboard"
MARKER = "<!-- OLIST_DATA -->"


def rows(path):
    with (ROOT / "data" / path).open(encoding="utf-8-sig", newline="") as src:
        yield from csv.DictReader(src)


def cents(value):
    return int(round(Decimal(value or "0") * 100))


def segment(row):
    r, f, m = (int(float(row[key])) for key in ("r_score", "f_score", "m_score"))
    if r >= 4 and f >= 4 and m >= 4:
        return "高价值客户"
    if r >= 4 and f >= 3:
        return "潜力客户"
    if r <= 2:
        return "流失风险客户"
    return "普通客户"


def dataset():
    # [已送达, 商品分, 含运费分, 有效履约, 延迟, 配送天数和, 配送样本,
    #  评分和, 评分样本, 延迟评分和, 延迟评分样本, 准时评分和, 准时评分样本]
    groups = defaultdict(lambda: [0] * 13)
    categories = defaultdict(lambda: [0, 0, set()])
    segments = defaultdict(lambda: [0, 0])
    delivered = set()
    bounds = []
    for row in rows("processed/order_fact.csv"):
        date = row["purchase_date"]
        bounds.append(date)
        if row["order_status"] != "delivered":
            continue
        delivered.add(row["order_id"])
        g = groups[date[:7], row["customer_state"]]
        g[0] += 1
        g[1] += cents(row["item_revenue"])
        g[2] += cents(row["total_value"])
        complete = bool(row["order_delivered_customer_date"] and row["order_estimated_delivery_date"])
        late = row["is_late"].lower() == "true"
        g[3] += complete
        g[4] += complete and late
        if row["delivery_days"]:
            g[5] += float(row["delivery_days"])
            g[6] += 1
        score = round(Decimal(row["review_score"])) if row["review_score"] else 0
        if 1 <= score <= 5:
            g[7] += score
            g[8] += 1
            if complete:
                slot = 9 if late else 11
                g[slot] += score
                g[slot + 1] += 1
    lookup = {r["product_id"]: r["category_name"] or "unknown" for r in rows("processed/products_enriched.csv")}
    for row in rows("raw/olist_order_items_dataset.csv"):
        order = row["order_id"]
        if order not in delivered:
            continue
        g = categories[lookup.get(row["product_id"], "unknown")]
        g[0] += cents(row["price"])
        g[1] += 1
        g[2].add(order)
    for row in rows("processed/customer_rfm.csv"):
        g = segments[segment(row)]
        g[0] += 1
        g[1] += cents(row["monetary"])
    return {
        "dates": [min(bounds), max(bounds)],
        "series": [[month, state, *g] for (month, state), g in sorted(groups.items())],
        "products": [[name, price, count, len(orders)] for name, (price, count, orders) in sorted(categories.items())],
        "rfm": [[name, *g] for name, g in segments.items()],
    }


def build():
    source = (DASH / "olist_dashboard.template.html").read_text(encoding="utf-8")
    if source.count(MARKER) != 1:
        raise ValueError("The HTML template must contain exactly one data marker.")
    payload = json.dumps(dataset(), ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c")
    output = DASH / "olist_dashboard.html"
    output.write_text(source.replace(MARKER, payload), encoding="utf-8", newline="\n")
    print(output)


if __name__ == "__main__":
    build()
