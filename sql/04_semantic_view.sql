
USE ecommerce_project_sql;


/**VISTA 1: vw_order_items_enriched
 **/
CREATE OR REPLACE VIEW vw_order_items_enriched AS
SELECT
    oi.order_item_pk,
    oi.order_id,
    o.order_status,
    o.order_purchase_timestamp,
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m-01') AS month_start,
    YEAR(o.order_purchase_timestamp) AS order_year,
    MONTH(o.order_purchase_timestamp) AS order_month,
    oi.price,
    oi.freight_value,
    (oi.price + oi.freight_value) AS total_item_value,
    p.product_category_name AS category,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    s.seller_id,
    s.seller_city,
    s.seller_state
FROM fct_order_items oi
INNER JOIN dim_orders o ON oi.order_id = o.order_id
INNER JOIN dim_products p ON oi.product_id = p.product_id
INNER JOIN dim_customers c ON o.customer_id = c.customer_id
INNER JOIN dim_sellers s ON oi.seller_id = s.seller_id;


/**VISTA 2: vw_logistic_performance
 * 
 */
CREATE OR REPLACE VIEW vw_logistic_performance AS
SELECT 
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp AS purchase_at,
    order_delivered_customer_date AS delivered_at,
    order_estimated_delivery_date AS estimated_at,
    DATEDIFF(order_delivered_customer_date, order_purchase_timestamp) AS days_to_deliver,
    DATEDIFF(order_estimated_delivery_date, order_delivered_customer_date) AS delivery_margin_days,
    CASE 
        WHEN order_delivered_customer_date <= order_estimated_delivery_date THEN 'A tiempo'
        WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 'Con retraso'
        ELSE 'Pendiente/Extraviado'
    END AS delivery_status
FROM dim_orders
WHERE order_status = 'delivered';

/** * VISTA 3: vw_monthly_sales_kpi
 * OBJETIVO: Resumen ejecutivo mensual.
 */
CREATE OR REPLACE VIEW vw_monthly_sales_kpi AS
SELECT
    month_start,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(order_item_pk) AS total_items_sold,
    SUM(price) AS net_revenue,
    SUM(total_item_value) AS gross_revenue,
    AVG(price) AS avg_item_price
FROM vw_order_items_enriched
GROUP BY month_start;

-- Validación rápida
SELECT * FROM vw_order_items_enriched LIMIT 5;