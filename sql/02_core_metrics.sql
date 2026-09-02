# 订单状态
SELECT order_status, COUNT(*) AS order_count
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;


# 月度销售额和订单量
SELECT
	DATE_FORMAT(oa.`purchase_time`, '%Y-%m') AS `month`,
	COUNT(DISTINCT oa.`order_id`) AS order_count,
	ROUND(SUM(i.`price`), 2) AS product_revenue,
	ROUND(SUM(i.`price` + i.`freight_value`), 2) AS revenue_with_freight,
	ROUND(
		SUM(i.`price` + i.`freight_value`)
		/ COUNT(DISTINCT oa.`order_id`),
		2
	) AS avg_order_value
FROM orders_analysis oa
JOIN order_items i 
	ON i.`order_id` = oa.`order_id`
WHERE oa.`order_status` = 'delivered'
GROUP BY `month`
ORDER BY `month`;


# 商品类别排名
SELECT
	COALESCE(t.`product_category_name_english`,
		 p.`product_category_name`,
		 'unknown') AS category,
	COUNT(DISTINCT i.`order_id`) AS order_count,
	ROUND(SUM(i.`price`), 2) AS product_revenue
FROM order_items i
JOIN orders o 
	ON o.`order_id` = i.`order_id`
JOIN products p 
	ON p.`product_id` = i.`product_id`
LEFT JOIN category_translation t 
	ON t.`product_category_name` = p.`product_category_name`
WHERE o.`order_status` = 'delivered'
GROUP BY category
ORDER BY product_revenue DESC
LIMIT 20;


# 地区销售排名
SELECT 
	c.`customer_state`,
	COUNT(DISTINCT o.`order_id`) AS order_count,
	ROUND(SUM(i.`price` + i.`freight_value`), 2) AS revenue
FROM orders o
JOIN customers c 
	ON c.`customer_id` = o.`customer_id`
JOIN order_items i 
	ON i.`order_id` = o.`order_id`
WHERE o.`order_status` = 'delivered'
GROUP BY c.`customer_state`
ORDER BY revenue DESC;


# 取消率
SELECT 
	COUNT(*) AS all_orders,
	SUM(order_status = 'canceled') AS candeled_orders,
	ROUND(SUM(order_status = 'canceled') / COUNT(*) * 100, 2)
		AS cancel_rate_pct
FROM orders;


# 物流延迟率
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


# 用户复购率
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) AS customer_count,
    SUM(order_count >= 2) AS repeat_customer_count,
    ROUND(
        SUM(order_count >= 2) / COUNT(*) * 100,
        2
    ) AS repeat_rate_pct
FROM customer_orders;


# 防止一对多连接重复金额
# 先按订单聚合，再连接
CREATE OR REPLACE VIEW order_fact_sql AS
SELECT
    o.order_id,
    o.customer_id,
    o.order_status,
    item_summary.item_count,
    item_summary.item_revenue,
    item_summary.freight_value,
    payment_summary.payment_value,
    review_summary.review_score
FROM orders o
LEFT JOIN (
    SELECT
        order_id,
        COUNT(*) AS item_count,
        SUM(price) AS item_revenue,
        SUM(freight_value) AS freight_value
    FROM order_items
    GROUP BY order_id
) item_summary ON item_summary.order_id = o.order_id
LEFT JOIN (
    SELECT order_id, SUM(payment_value) AS payment_value
    FROM order_payments
    GROUP BY order_id
) payment_summary ON payment_summary.order_id = o.order_id
LEFT JOIN (
    SELECT order_id, AVG(review_score) AS review_score
    FROM order_reviews
    GROUP BY order_id
) review_summary ON review_summary.order_id = o.order_id;






