CREATE DATABASE IF NOT EXISTS ecommerce_project_sql;
USE ecommerce_project_sql;

/* ---------- Staging ----------*/
DROP TABLE IF EXISTS stg_customers_raw;
DROP TABLE IF EXISTS stg_products_raw;
DROP TABLE IF EXISTS stg_product_name_translation_raw;
DROP TABLE IF EXISTS stg_sellers_raw;
DROP TABLE IF EXISTS stg_orders_raw;
DROP TABLE IF EXISTS stg_order_items_raw;
DROP TABLE IF EXISTS stg_order_payments_raw;

CREATE TABLE stg_customers_raw (
	customer_id VARCHAR(255),
	customer_unique_id VARCHAR(255),
	customer_zip_code_prefix VARCHAR(50),
	customer_city VARCHAR(150),
	customer_state VARCHAR(50),
	ingested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_products_raw (
	product_id VARCHAR(255),
	product_category_name VARCHAR(255),
	product_name_lenght VARCHAR(50),
	product_description_lenght VARCHAR(50),
	product_photos_qty VARCHAR(50),
	product_weight_g VARCHAR(50),
	product_lenght_cm VARCHAR(50),
	product_height_cm VARCHAR(50),
	product_width_cm VARCHAR(50),
	ingested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_product_name_translation_raw (
	product_category_name VARCHAR(255),
	product_category_name_english VARCHAR(255),
	ingested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_sellers_raw(
	seller_id VARCHAR(255),
	seller_zip_code_prefix VARCHAR(50),
	seller_city VARCHAR(150),
	seller_state VARCHAR(50),
	ingested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_orders_raw(
	order_id VARCHAR(255),
	customer_id VARCHAR(255),
	order_status VARCHAR(100),
	order_purchase_timestamp VARCHAR(100),
	order_approved_at VARCHAR(100),
	order_delivered_carrier_date VARCHAR(100),
	order_delivered_customer_date VARCHAR(100),
	order_estimated_delivery_date VARCHAR(100),
	ingested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_order_items_raw(
	order_id VARCHAR(255),
	order_item_id VARCHAR(50),
	product_id VARCHAR(255),
	seller_id VARCHAR(255),
	shipping_limit_date VARCHAR(100),
	price VARCHAR(100),
	freight_value VARCHAR(100),
	ingested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE stg_order_payments_raw(
	order_id VARCHAR(255),
	payment_sequential VARCHAR(50),
	payment_type VARCHAR(100),
	payment_installments VARCHAR(50),
	payment_value VARCHAR(100),
	ingested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
/* ---------- Core ----------*/
DROP TABLE IF EXISTS fct_order_items;
DROP TABLE IF EXISTS dim_customers;
DROP TABLE IF EXISTS dim_products;
DROP TABLE IF EXISTS dim_sellers;
DROP TABLE IF EXISTS dim_orders;

CREATE TABLE dim_customers(
	customer_id VARCHAR(50) PRIMARY KEY,
	customer_unique_id VARCHAR(50) NOT NULL,
	customer_city VARCHAR(150) NOT NULL,
	customer_state VARCHAR(2) NOT NULL
);
CREATE TABLE dim_products(
	product_id VARCHAR(50) PRIMARY KEY,
	product_category_name VARCHAR(150) NOT NULL,
	product_weight_g INT
);
CREATE TABLE dim_sellers(
	seller_id VARCHAR(50) PRIMARY KEY,
	seller_city VARCHAR(150) NOT NULL,
	seller_state VARCHAR(2)
);
CREATE TABLE dim_orders(
	order_id VARCHAR(50) PRIMARY KEY,
	customer_id VARCHAR(50) NOT NULL,
	order_status VARCHAR(50),
	order_purchase_timestamp DATETIME NOT NULL,
	order_delivered_customer_date DATETIME,
	order_estimated_delivery_date DATETIME NOT NULL
);
CREATE TABLE fct_order_items(
	order_item_pk INT AUTO_INCREMENT PRIMARY KEY,
	order_id VARCHAR(50) NOT NULL,
	order_item_id INT NOT NULL,
	product_id VARCHAR(50) NOT NULL,
	seller_id VARCHAR(50) NOT NULL,
	price DECIMAL(14,2) NOT NULL,
	freight_value DECIMAL(14,2) NOT NULL,
	FOREIGN KEY (order_id) REFERENCES dim_orders(order_id),
	FOREIGN KEY (product_id) REFERENCES dim_products(product_id),
	FOREIGN KEY (seller_id) REFERENCES dim_sellers(seller_id),
	INDEX idx_order_id(order_id),
	INDEX idx_product_id(product_id)
	
); 

