
/* =========================================================================
   NOTA:
   Los datos fueron cargados utilizando el asistente de DBeaver para evitar 
   problemas con las rutas de cada PC y las restricciones de seguridad de MySQL 
   para 'LOAD DATA LOCAL INFILE'.
   
   Este script se considera superado únicamente si todos los campos de 'error', 
   'alerta' o 'invalida' devuelven un valor de 0.
   =========================================================================*/
   USE ecommerce_project_sql;
   
/* ---------- Checks de volumen ---------- */
SELECT 'stg_customers_raw' AS tabla_name, COUNT(*) AS n_row FROM stg_customers_raw
UNION ALL 
SELECT 'stg_products_raw' AS tabla_name, COUNT(*) AS n_row FROM stg_products_raw
UNION ALL 
SELECT 'stg_product_name_translation_raw' AS tabla_name, COUNT(*) AS n_row FROM stg_product_name_translation_raw
UNION ALL 
SELECT 'stg_sellers_raw' AS tabla_name, COUNT(*) AS n_row FROM stg_sellers_raw
UNION all
SELECT 'stg_orders_raw' AS tabla_name, COUNT(*) AS n_row FROM stg_orders_raw
UNION ALL
SELECT 'stg_order_items_raw' AS tabla_name, COUNT(*) AS n_row FROM stg_order_items_raw
UNION ALL
SELECT 'stg_order_payments_raw' AS 'tabla_name', COUNT(*) AS n_row FROM stg_order_payments_raw;

/* ---------- Muestras ---------- */
SELECT * FROM stg_customers_raw LIMIT 10;
SELECT * FROM stg_products_raw LIMIT 10;
SELECT * FROM stg_product_name_translation_raw LIMIT 10;
SELECT * FROM stg_sellers_raw LIMIT 10;
SELECT * FROM stg_orders_raw LIMIT 10;
SELECT * FROM stg_order_items_raw LIMIT 10;
SELECT * FROM stg_order_payments_raw LIMIT 10;

/* ---------- Checks de parseabilidad ---------- */
-- Verificamos que los ids no se hayan truncados  o corrompidos.
-- Formato hexadecimal de 32 caracteres.
SELECT 'customer (ID)' AS entidad,
	SUM(CASE WHEN LENGTH(customer_id) != 32 THEN 1 ELSE 0 END) AS ids_longtud_erroneas,
	SUM(CASE WHEN customer_id NOT REGEXP '^[a-f0-9]+$' THEN 1 ELSE 0 END) AS ids_caracteres_invalidos,
	SUM(CASE WHEN customer_id IS NULL OR customer_id ='' THEN 1 ELSE 0 END) AS ids_nulos_o_vacios
FROM stg_customers_raw
UNION ALL
SELECT 'products (ID)',
	SUM(CASE WHEN LENGTH(product_id) != 32 THEN 1 ELSE 0 END) AS ids_longtud_erroneas,
	SUM(CASE WHEN product_id NOT REGEXP '^[a-f0-9]+$' THEN 1 ELSE 0 END) AS ids_caracteres_invalidos,
	SUM(CASE WHEN product_id IS NULL OR product_id ='' THEN 1 ELSE 0 END) AS ids_nulos_o_vacios
FROM stg_products_raw
UNION ALL
SELECT 'sellers (ID)',
	SUM(CASE WHEN LENGTH(seller_id) != 32 THEN 1 ELSE 0 END) AS ids_longtud_erroneas,
	SUM(CASE WHEN seller_id NOT REGEXP '^[a-f0-9]+$' THEN 1 ELSE 0 END) AS ids_caracteres_invalidos,
	SUM(CASE WHEN seller_id IS NULL OR seller_id ='' THEN 1 ELSE 0 END) AS ids_nulos_o_vacios
FROM stg_sellers_raw
UNION ALL
SELECT 'orders (ID)',
	SUM(CASE WHEN LENGTH(order_id) != 32 THEN 1 ELSE 0 END) AS ids_longtud_erroneas,
	SUM(CASE WHEN order_id  NOT REGEXP '^[a-f0-9]+$' THEN 1 ELSE 0 END) AS ids_caracteres_invalidos,
	SUM(CASE WHEN order_id IS NULL OR order_id ='' THEN 1 ELSE 0 END) AS ids_nulos_o_vacios
FROM stg_orders_raw;


/* 
 * Auditoría de fechas (formato ISO YYYY-MM-DD  HH:MM:SS)
 **/
SELECT 'order date' AS entidad,
	SUM(CASE WHEN STR_TO_DATE(order_purchase_timestamp, '%Y-%m-%d %H:%i:%s') IS NULL
		AND order_purchase_timestamp !='' THEN 1 ELSE 0 END) AS fecha_compra_invalida,
	SUM(CASE WHEN STR_TO_DATE(order_delivered_customer_date, '%Y-%m-%d %H:%i:%s') IS NULL
		AND order_delivered_customer_date != '' THEN 1 ELSE 0 END) AS fecha_entrega_invalida
FROM stg_orders_raw;

/*
 * Comprobación de traduciones y precio
 **/
SELECT 'precios items' AS control,
	SUM(CASE WHEN price REGEXP '[^0-9.]' THEN 1 ELSE 0 END) AS precio_formato_invalido
FROM stg_order_items_raw
UNION ALL
SELECT 'traducciones',
	SUM(CASE WHEN product_category_name IS NULL OR product_category_name = '' THEN 1 ELSE 0 END) AS nombre_vacio_o_nulo
FROM stg_product_name_translation_raw;

/*
 *-Identificación pedidos en stg_orders_raw que NO tienen registros en stg_order_items_raw.
 *-Comprobación de duplicados
 *-Outliers en price
 */

SELECT 'pedidos sin item' AS alerta,
	COUNT(*) AS cantidad 
FROM stg_orders_raw o
LEFT JOIN stg_order_items_raw oi ON o.order_id = oi.order_id
WHERE oi.order_id IS NULL
UNION ALL 
SELECT 'productos duplicados',
	COUNT(*) - COUNT(DISTINCT product_id)
FROM stg_products_raw
UNION ALL
SELECT 'outliers precio',
	COUNT(*)
FROM stg_order_items_raw
WHERE CAST(price AS DECIMAL(14,2)) <= 0;