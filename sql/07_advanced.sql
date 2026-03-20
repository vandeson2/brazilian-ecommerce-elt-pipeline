
USE ecommerce_project_sql;


/* ---------- Function ---------- */
DELIMITER //

DROP FUNCTION IF EXISTS fn_customer_level //

CREATE FUNCTION  fn_customer_level(total_spend DECIMAL(14, 2))
RETURNS VARCHAR(20)
DETERMINISTIC
BEGIN
	DECLARE customer_level VARCHAR(20);
	
	IF total_spend > 5000 THEN 
		SET customer_level = 'Platinum';
	ELSEIF total_spend > 1000 THEN 
		SET customer_level = 'Gold';
	ELSE 
		SET customer_level = 'Standard';
	END IF;
	
	RETURN customer_level;
END //

DELIMITER ;

/* ---------- Procedure ---------- */


DELIMITER //

DROP PROCEDURE IF EXISTS sp_monthly_sales_report //

CREATE PROCEDURE sp_monthly_sales_report(IN p_year INT, IN p_month INT)
BEGIN
	IF p_month NOT BETWEEN 1 AND 12 THEN
		SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = 'Error: El mes debe estar entre 1 y 12.';
	ELSEIF p_year < 2016 OR p_year > 2018 THEN
		SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = 'Error: Año fuera del rango del dataset (2016-2018).';
	ELSE 
	    SELECT 
	        category,
	        COUNT(DISTINCT order_id) AS total_orders,
	        ROUND(SUM(total_item_value), 2) AS total_revenue
	    FROM vw_order_items_enriched
	    WHERE order_year = p_year 
	      AND order_month = p_month
	    GROUP BY category
	    ORDER BY total_revenue DESC;
	END IF;
END //

DELIMITER ;

/* ---------- Auditoría ---------- */
-- Tabla para el trigger
CREATE TABLE IF NOT EXISTS data_quality_logs(
	log_id INT AUTO_INCREMENT PRIMARY KEY,
	table_name VARCHAR(50) NOT NULL,
	event_type VARCHAR(20) NOT NULL,
	error_description TEXT,
	event_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

/* ---------- Trigger ---------- */
DELIMITER //

DROP TRIGGER IF EXISTS tr_check_price_before_insert //

CREATE TRIGGER tr_check_price_before_insert
BEFORE INSERT ON fct_order_items
FOR EACH ROW
BEGIN
	IF NEW.price <= 0 THEN
		INSERT INTO data_quality_logs(table_name, event_type, error_description)
		VALUES ('fct_order_items', 'INSERT_REJECTED',
				CONCAT('Precio inválido: ', NEW.price, ' para el product: ', NEW.product_id));
		
	SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = 'Error: El precio del producto debe ser mayor a cero. Intento registrado en auditoría.';
	END IF;
END //


DELIMITER ;


/* ---------- Smoke tests ---------- */
SELECT 
    customer_unique_id,
    ROUND(SUM(total_item_value), 2) AS total_spend,
    fn_customer_level(SUM(total_item_value)) AS loyalty_tier
FROM vw_order_items_enriched 
GROUP BY customer_unique_id
ORDER BY total_spend DESC
LIMIT 10;

CALL sp_monthly_sales_report(2018, 05);

SELECT * FROM data_quality_logs;