CREATE DATABASE IF NOT EXISTS olist_analysis
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;

USE olist_analysis;

SELECT DATABASE();

SHOW TABLES;

DESCRIBE orders;
DESCRIBE order_items;
DESCRIBE customers;
SELECT COUNT(*) AS order_rows FROM orders;
SELECT COUNT(*) AS item_rows FROM order_items;


SHOW COLUMNS FROM orders LIKE '%timestamp%';

SHOW COLUMNS FROM orders
WHERE FIELD LIKE '%timestamp%'
   OR FIELD LIKE '%_at'
   OR FIELD LIKE '%_date';
   
SELECT
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date
FROM orders
LIMIT 5;

CREATE OR REPLACE VIEW orders_analysis AS
SELECT
    order_id,
    customer_id,
    order_status,
    STR_TO_DATE(order_purchase_timestamp, '%Y-%m-%d %H:%i:%s') AS purchase_time,
    STR_TO_DATE(order_approved_at, '%Y-%m-%d %H:%i:%s') AS approved_time,
    STR_TO_DATE(order_delivered_carrier_date, '%Y-%m-%d %H:%i:%s') AS carrier_time,
    STR_TO_DATE(order_delivered_customer_date, '%Y-%m-%d %H:%i:%s') AS delivered_time,
    STR_TO_DATE(order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s') AS estimated_time
FROM orders;


SELECT *
FROM orders_analysis
LIMIT 5;

SELECT
    COUNT(*) AS total_rows,
    SUM(purchase_time IS NULL) AS purchase_time_null,
    SUM(approved_time IS NULL) AS approved_time_null,
    SUM(carrier_time IS NULL) AS carrier_time_null,
    SUM(delivered_time IS NULL) AS delivered_time_null,
    SUM(estimated_time IS NULL) AS estimated_time_null
FROM orders_analysis;


SELECT
    SUM(order_purchase_timestamp IS NOT NULL
        AND STR_TO_DATE(order_purchase_timestamp, '%Y-%m-%d %H:%i:%s') IS NULL) AS bad_purchase,
    SUM(order_approved_at IS NOT NULL
        AND STR_TO_DATE(order_approved_at, '%Y-%m-%d %H:%i:%s') IS NULL) AS bad_approved,
    SUM(order_delivered_carrier_date IS NOT NULL
        AND STR_TO_DATE(order_delivered_carrier_date, '%Y-%m-%d %H:%i:%s') IS NULL) AS bad_carrier,
    SUM(order_delivered_customer_date IS NOT NULL
        AND STR_TO_DATE(order_delivered_customer_date, '%Y-%m-%d %H:%i:%s') IS NULL) AS bad_delivered,
    SUM(order_estimated_delivery_date IS NOT NULL
        AND STR_TO_DATE(order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s') IS NULL) AS bad_estimated
FROM orders;



SELECT
    DATE_FORMAT(purchase_time, '%Y-%m') AS MONTH,
    COUNT(*) AS order_count
FROM orders_analysis
GROUP BY DATE_FORMAT(purchase_time, '%Y-%m')
ORDER BY MONTH;

