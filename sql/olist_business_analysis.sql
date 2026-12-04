-- Brazilian E-Commerce Business Analysis
-- Database: olist_ecommerce
-- Table: olist_master

USE olist_ecommerce;


-- Q1. Monthly GMV and Order Trend
SELECT
    DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS order_month,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(price), 2) AS total_gmv,
    ROUND(
        SUM(price) / COUNT(DISTINCT order_id), 2
    ) AS average_order_value
FROM olist_master
WHERE order_status = 'delivered'
GROUP BY DATE_FORMAT(order_purchase_timestamp, '%Y-%m')
ORDER BY order_month;

/*
Q1 BUSINESS INSIGHTS:

1. Highest GMV: November 2017 (R$987,765.37)
2. Highest Orders: November 2017 (7,289)
3. Lowest AOV: July 2017 (R$124.38)
4. Highest AOV: October 2016 (R$152.17)
5. Monthly order volume increased significantly during 2018.
6. November 2016 has no delivered orders.
*/

-- Q2. Top 10 Product Categories by GMV
SELECT
    product_category_name_english AS product_category,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(*) AS total_items,
    ROUND(SUM(price), 2) AS total_gmv,
    ROUND(
        SUM(price) / SUM(SUM(price)) OVER () * 100, 2
    ) AS gmv_contribution_pct
FROM olist_master
WHERE order_status = 'delivered'
  AND product_category_name_english IS NOT NULL
GROUP BY product_category_name_english
ORDER BY total_gmv DESC
LIMIT 10;

/*
Q2 BUSINESS INSIGHTS:

1. Highest GMV: Health & Beauty (R$1,233,131.72)
2. Second highest: Watches & Gifts (R$1,166,176.98)
3. Highest Orders: Bed, Bath & Table (9,272)
4. Top 5 categories contribute 40.36% GMV.
5. Top 10 categories contribute 63.27% GMV.
6. Highest GMV category is different from highest order-volume category.
*/

-- Q3. State-wise Sales Performance
SELECT
    customer_state AS state,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT customer_unique_id) AS total_customers,
    ROUND(SUM(price), 2) AS total_gmv,
    ROUND(
        SUM(price) / SUM(SUM(price)) OVER () * 100, 2
    ) AS gmv_contribution_pct,
    ROUND(
        SUM(price) / COUNT(DISTINCT order_id), 2
    ) AS average_order_value
FROM olist_master
WHERE order_status = 'delivered'
GROUP BY customer_state
ORDER BY total_gmv DESC;

/*
Q3 BUSINESS INSIGHTS:

1. Highest GMV: SP (R$5,067,633.16)
2. Second highest GMV: RJ (R$1,759,651.13)
3. Highest Orders: SP (40,501)
4. Top 3 states contribute 63.38% of total GMV.
5. Highest AOV: PB (R$217.77), with 517 orders.
6. Lowest AOV: SP (R$125.12).

Business Interpretation:
SP dominates overall sales performance.
High AOV does not necessarily indicate high total GMV.
Sales are concentrated in SP, RJ and MG.
*/

-- Q4. Repeat vs One-time Custtomers
WITH customer_orders AS (
    SELECT
        customer_unique_id,
        COUNT(DISTINCT order_id) AS total_orders,
        SUM(price) AS total_gmv
    FROM olist_master
    WHERE order_status = 'delivered'
    GROUP BY customer_unique_id
),

customer_segments AS (
    SELECT
        customer_unique_id,
        total_orders,
        total_gmv,
        CASE
            WHEN total_orders = 1 THEN 'One-time'
            ELSE 'Repeat'
        END AS customer_type
    FROM customer_orders
)

SELECT
    customer_type,
    COUNT(*) AS total_customers,
    SUM(total_orders) AS total_orders,
    ROUND(SUM(total_gmv), 2) AS total_gmv,
    ROUND(
        SUM(total_gmv) /
        SUM(SUM(total_gmv)) OVER () * 100, 2
    ) AS gmv_contribution_pct,
    ROUND(AVG(total_gmv), 2) AS avg_gmv_per_customer,
    ROUND(AVG(total_orders), 2) AS avg_orders_per_customer
FROM customer_segments
GROUP BY customer_type
ORDER BY total_customers DESC;

/*
Q4 BUSINESS INSIGHTS: Repeat vs One-time Customers

1. One-time customers: 90,557 (approximately 97%).
2. Repeat customers: 2,801 (approximately 3%).
3. One-time customers contribute 94.49% of GMV.
4. Repeat customers contribute 5.51% of GMV.
5. Average GMV per repeat customer: R$260.05.
6. Average GMV per one-time customer: R$137.96.
7. Repeat customers generate approximately 1.88x
   higher GMV per customer.

Business Interpretation:
Repeat customers are a small customer segment but
generate higher average GMV per customer.
Customer retention and repeat-purchase strategies
could be explored as potential growth opportunities.

Note:
This analysis is based on historical delivered orders.
One-time purchase behaviour does not necessarily
indicate customer dissatisfaction.
*/ 

-- Q5. Top Sellers by GMV
SELECT
    seller_id,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(*) AS total_items,
    ROUND(SUM(price), 2) AS total_gmv,
    ROUND(
        SUM(price) / SUM(SUM(price)) OVER () * 100, 2
    ) AS gmv_contribution_pct,
    ROUND(
        SUM(price) / COUNT(DISTINCT order_id), 2
    ) AS avg_gmv_per_order
FROM olist_master
WHERE order_status = 'delivered'
  AND seller_id IS NOT NULL
GROUP BY seller_id
ORDER BY total_gmv DESC
LIMIT 10;

/*
Q5 BUSINESS INSIGHTS: Top Sellers by GMV

1. Highest GMV seller:
   4869f7a5... - R$226,987.93 (1.72%).

2. Second highest GMV seller:
   53243585... - R$217,940.44 (1.65%).

3. Highest order volume:
   4a3ca931... - 1,772 orders.

4. Highest average GMV per order:
   53243585... - R$626.27.

5. Top 10 sellers contribute approximately 13.29%
   of total delivered GMV.

Business Interpretation:
The seller with the highest GMV is not necessarily
the seller with the highest order volume.
Some sellers generate higher GMV per order despite
handling fewer orders.
Sales are distributed across multiple sellers.
*/

-- Q6. Payment Method Analysis

/*
Q6 BUSINESS INSIGHTS: Payment Method Analysis

1. Credit Card:
   76,505 orders
   Total Payment Value: R$12,542,084.19

2. Boleto:
   19,784 orders
   Total Payment Value: R$2,869,361.27

3. Voucher:
   3,866 orders
   Total Payment Value: R$379,436.87

4. Debit Card:
   1,528 orders
   Total Payment Value: R$217,989.79

5. Not Defined:
   3 orders
   Total Payment Value: R$0

Business Interpretation:
- Credit Card is the most commonly used payment method.
- Credit Card and Boleto together contribute
  96.26% of total payment value.
- Voucher and Debit Card have comparatively
  smaller payment contributions.

Note:
Payment analysis includes all order statuses.
These figures should not be directly compared
with delivered-only GMV.
*/
