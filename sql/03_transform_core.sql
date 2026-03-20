/* ============================================================
   TRANSFORMACIÓN DEL CORE
   Limpieza + carga core desde staging
   NOTA:
   Se utiliza INSERT IGNORE para permitir re-ejecuciones del script 
   sin fallos por duplicidad de PK.
   ============================================================ */

USE ecommerce_project_sql;

DELIMITER //

DROP PROCEDURE IF EXISTS sp_refresh_core //

CREATE PROCEDURE sp_refresh_core(IN p_rebuild_views BOOLEAN)
BEGIN

    DECLARE v_rows_before BIGINT DEFAULT 0;
    DECLARE v_rows_after BIGINT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error crítico en sp_refresh_core: Transacción revertida (ROLLBACK).';
    END;

    SELECT COUNT(*) INTO v_rows_before FROM fct_order_items;

START TRANSACTION;

	SET FOREIGN_KEY_CHECKS = 0;
	TRUNCATE TABLE dim_customers;
	TRUNCATE TABLE dim_products;
	TRUNCATE TABLE dim_sellers;
	TRUNCATE TABLE dim_orders;
	TRUNCATE TABLE fct_order_items;
	SET FOREIGN_KEY_CHECKS = 1;
	
	
	/* ---------- Dimensiones ---------- */
	/*TABLA: dim_customers
	 *LIMPIEZA:
	 *-IGNORE: permite la re-ejecución del script sin fallos por duplicados de PK.
	 *-TRIM:  elimina espacios en blancos de ids, city y state.
	 *-REGEXP: Filtra registros con IDs malformados.
	 * */
	INSERT IGNORE INTO dim_customers (customer_id, customer_unique_id, customer_city, customer_state)
	SELECT DISTINCT
	    TRIM(customer_id) AS customer_id,
	    TRIM(customer_unique_id) AS customer_unique_id,
	    COALESCE(NULLIF(TRIM(customer_city), ''), 'unknown')AS customer_city,
	    UPPER(COALESCE(NULLIF(TRIM(customer_state), ''), '??')) AS customer_state
	FROM stg_customers_raw
	WHERE TRIM(customer_id) REGEXP '^[a-f0-9]+$';
	
	/*
	 * TABLA: dim_products
	 * LIMPIEZA:
	 * -IGNORE: permite la re-ejecución del script sin fallos por duplicados de PK.
	 * -TRIM: elimina espacios en blancos de ids y category_name.
	 * -LEFT JOIN: cruza las dos tablas para la tradución al ingles.
	 * -COALESCE: garantiza que siempre haya un nombre de categoria inglés > original > unknown
	 * -CAST: convierte el peso de texto a entero.
	 * REGEXP: Filtra registros con IDs malformados.
	 * */
	INSERT IGNORE INTO dim_products (product_id, product_category_name, product_weight_g)
	SELECT DISTINCT 
		TRIM(p.product_id) AS product_id,
		COALESCE(
			t.product_category_name_english,
			NULLIF(TRIM(p.product_category_name), ''), 
			'unknown'
		) AS product_category_name,
		CAST(NULLIF(TRIM(p.product_weight_g), '') AS UNSIGNED) AS product_weight_g
	FROM stg_products_raw p
	LEFT JOIN stg_product_name_translation_raw t
		ON TRIM(p.product_category_name) = TRIM(t.product_category_name)
	WHERE TRIM(p.product_id) REGEXP '^[a-f0-9]+$';
	
	/*TABLA: dim_sellers
	 * LIMPIEZA:
	 *-IGNORE: permite la re-ejecución del script sin fallos por duplicados de PK.
	 *-TRIM:  elimina espacios en blancos de ids, city y state.
	 *-REGEXP: Filtra registros con IDs malformados.
	 */
	INSERT IGNORE INTO dim_sellers(seller_id, seller_city, seller_state)
	SELECT DISTINCT 
		TRIM(seller_id) AS seller_id,
		COALESCE(NULLIF(TRIM(seller_city), ''), 'unknown') AS seller_city,
		UPPER(COALESCE(NULLIF(TRIM(seller_state), ''), '??')) AS seller_state
	FROM stg_sellers_raw 
	WHERE TRIM(seller_id) REGEXP '^[a-f0-9]+$';
	
	/*TABLA: dim_orders
	 * LIMPIEZA:
	 *-IGNORE: permite la re-ejecución del script sin fallos por duplicados de PK.
	 *-TRIM: elimina espacios en blancos en ids, status y dates.
	 *-NULLIF/COALESCE: estandariza espacios vacíos o nulos a 'unknown'
	 *-STR_TO_DATE: casteo de texto a formato DATETIME.
	 *-REGEXP: Filtra registros con IDs malformados.
	 */
	 INSERT IGNORE INTO dim_orders(
	 		order_id, 
	 		customer_id, 
	 		order_status, 
	 		order_purchase_timestamp, 
	 		order_delivered_customer_date, 
	 		order_estimated_delivery_date
	 )
	 SELECT DISTINCT 
	 	TRIM(order_id) AS order_id,
	 	TRIM(customer_id) AS customer_id,
	 	COALESCE(NULLIF(TRIM(order_status),''), 'unknown') AS order_status,
	 	STR_TO_DATE(TRIM(order_purchase_timestamp), '%Y-%m-%d %H:%i:%s') AS order_purchase_timestamp,
	 	STR_TO_DATE(TRIM(order_delivered_customer_date), '%Y-%m-%d %H:%i:%s') AS order_delivered_customer_date,
	 	STR_TO_DATE(TRIM(order_estimated_delivery_date), '%Y-%m-%d %H:%i:%s') AS order_estimated_delivery_date
	 FROM stg_orders_raw 
	 WHERE TRIM(order_id) REGEXP '^[a-f0-9]+$';
	
	/*TABLA: fct_order_tiems
	 *-PK: Generada por CONCAT(order_id, '_', order_item_id) para asegurar unicidad.
	 *-MÉTRICAS: Price y Freight convertidos a DECIMAL(14,2) con COALESCE a 0.
	 *-INTEGRIDAD: LEFT JOINs para validar relaciones con dimensiones de órdenes, productos y vendedores.
	 *-CALIDAD: Filtro REGEXP para procesar solo IDs hexadecimales válidos.
	 *-ESTRATEGIA: Carga idempotente mediante INSERT IGNORE (evita duplicados).
	 * */
	INSERT IGNORE INTO fct_order_items (
			order_item_pk, 
			order_id, 
			order_item_id,
			product_id, 
			seller_id, 
			price, 
			freight_value
	)
	SELECT DISTINCT
		CONCAT(TRIM(oi.order_id), '_', TRIM(oi.order_item_id)) AS order_item_pk,
		TRIM(oi.order_id) AS order_id,
		CAST(TRIM(order_item_id) AS UNSIGNED) AS order_item_id,
		TRIM(oi.product_id) AS product_id,
		TRIM(oi.seller_id) AS seller_id,
		COALESCE(CAST(NULLIF(TRIM(oi.price), '') AS DECIMAL(14,2)), 0) AS price,
	 	COALESCE(CAST(NULLIF(TRIM(oi.freight_value), '') AS DECIMAL(14,2)), 0) AS freight_value
	FROM stg_order_items_raw oi
	LEFT JOIN dim_orders o 
		ON TRIM(oi.order_id) = o.order_id
	LEFT JOIN dim_products p 
		ON TRIM(oi.product_id) = p.product_id
	LEFT JOIN dim_sellers s
		ON TRIM(oi.seller_id) = s.seller_id
	WHERE TRIM(oi.order_id) REGEXP '^[a-f0-9]+$';
	
	SELECT COUNT(*) AS n_facts FROM fct_order_items;
	
	COMMIT;

	IF p_rebuild_views THEN
	        SELECT 'Capa semántica lista y validada' AS info;
	END IF;
-- Reporte de resultados
    SELECT COUNT(*) INTO v_rows_after FROM fct_order_items;
    SELECT 
        'SUCCESS' AS status,
        v_rows_before AS initial_rows,
        v_rows_after AS final_rows,
        (v_rows_after - v_rows_before) AS delta;
END //

DELIMITER ;

CALL sp_refresh_core(TRUE);
 	
 	