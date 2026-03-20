
/* ============================================================
   CHECKLIST DE CALIDAD Y MODELO
   ============================================================ */
USE ecommerce_project_sql;

-- 1) Nulos claves en core

SELECT
	'fct_order_items' AS table_name,
	SUM(CASE WHEN order_item_pk  IS NULL THEN 1 ELSE 0 END) AS null__pk,
	SUM(CASE WHEN order_id IS NULL THEN 1 ELSE 0 END) AS null_order,
	SUM(CASE WHEN order_item_id IS NULL THEN 1 ELSE 0 END) AS null_order_item,
	SUM(CASE WHEN product_id IS NULL THEN 1 ELSE 0 END) AS null_product,
	SUM(CASE WHEN seller_id IS NULL THEN 1 ELSE 0 END) AS null_seller,
	SUM(CASE WHEN price IS NULL OR price = 0 THEN 1 ELSE 0 END) AS null_price,
	SUM(CASE WHEN freight_value IS NULL THEN 1 ELSE 0 END) AS null_freight
FROM fct_order_items;

SELECT
	'dim_orders' AS table_name,
	SUM(CASE WHEN order_id IS NULL THEN 1 ELSE 0 END) AS null_pk,
	SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END) AS null_customer,
	SUM(CASE WHEN order_status IS NULL OR order_status = '' THEN 1 ELSE 0 END) AS null_status
FROM dim_orders;

SELECT 
	'dim_products' AS table_name,
	SUM(CASE WHEN product_id IS NULL THEN 1 ELSE 0 END) AS null_pk,
	SUM(CASE WHEN product_category_name IS NULL OR product_category_name = '' THEN 1 ELSE 0 END) AS null_category_name
FROM dim_products;

SELECT 
	'dim_sellers' AS table_name,
	SUM(CASE WHEN seller_id IS NULL THEN 1 ELSE 0 END) AS null_pk,
	SUM(CASE WHEN seller_city IS NULL OR seller_city ='' THEN 1 ELSE 0 END) AS null_city,
	SUM(CASE WHEN seller_state IS NULL OR seller_state='' THEN 1 ELSE 0 END) AS null_state
FROM dim_sellers;

SELECT 
	'dim_customers' AS table_name,
	SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END) AS null_pk,
	SUM(CASE WHEN customer_unique_id IS NULL THEN 1 ELSE 0 END) AS null_unique_id,
	SUM(CASE WHEN customer_city IS NULL OR customer_city='' THEN 1 ELSE 0 END) AS null_city,
	SUM(CASE WHEN customer_state IS NULL OR customer_state='' THEN 1 ELSE 0 END) AS null_state
FROM dim_customers;

-- 2) Orfandad de claves foraneas (no deberia haber)
SELECT 
    'fct_order_items' AS table_name,
    SUM(CASE WHEN p.product_id IS NULL THEN 1 ELSE 0 END) AS orphaned_products,
    SUM(CASE WHEN s.seller_id IS NULL THEN 1 ELSE 0 END) AS orphaned_sellers,
    SUM(CASE WHEN o.order_id IS NULL THEN 1 ELSE 0 END) AS orphaned_orders
FROM fct_order_items oi
LEFT JOIN dim_products p ON oi.product_id = p.product_id
LEFT JOIN dim_sellers s ON oi.seller_id = s.seller_id
LEFT JOIN dim_orders o ON oi.order_id = o.order_id;

-- 3) Duplicado de negocio (nivel items)
SELECT 
	order_id,
	order_item_id,
	product_id,
	seller_id,
	price,
	COUNT(*) AS n_dups
FROM fct_order_items
GROUP BY order_id, order_item_id, product_id, seller_id, price
HAVING COUNT(*) > 1
ORDER BY n_dups DESC;	

SELECT 'dim_orders' AS table_name, COUNT(*) - COUNT(DISTINCT order_id) AS duplicate  FROM dim_orders
UNION ALL
SELECT 'dim_products', COUNT(*) - COUNT(DISTINCT product_id) FROM dim_products 
UNION ALL
SELECT 'dim_sellers', COUNT(*) - COUNT(DISTINCT seller_id) FROM dim_sellers 
UNION ALL 
SELECT 'dim_customers', COUNT(*) - COUNT(DISTINCT customer_id) FROM dim_customers;

-- 4) Rango de fechas
--  Resume del periodo analisado, comprobando que el dataset cubre el periodo esperado.
SELECT
	MIN(order_purchase_timestamp) AS first_order_date,
	MAX(order_purchase_timestamp) AS last_order_date,
	DATEDIFF(MAX(order_purchase_timestamp), MIN(order_purchase_timestamp)) AS total_days_coverage,
	COUNT(DISTINCT order_id) AS total_orders_in_period
FROM dim_orders; 

--  Detectar fechas imposibles
SELECT 
	'temporal_anomalies' AS table_name,
	SUM(CASE WHEN order_delivered_customer_date < order_purchase_timestamp THEN 1 ELSE 0 END) AS err_delivered_before_purchase,
	SUM(CASE WHEN order_estimated_delivery_date < order_purchase_timestamp THEN 1 ELSE 0 END) AS err_invalid_estimated
FROM dim_orders;


-- 5) Metrica fuera de rango. Anomalías de negocio.
SELECT 
	SUM(CASE WHEN price <= 0 THEN 1 ELSE 0 END) AS negative_price,
	SUM(CASE WHEN freight_value < 0 THEN 1 ELSE 0 END) AS negative_freight,
	SUM(CASE WHEN freight_value > price THEN 1 ELSE 0 END) AS freight_higher_than_price,
	SUM(CASE WHEN freight_value > 10000 THEN 1 ELSE 0 END) AS extreme_hight_price
FROM fct_order_items;
