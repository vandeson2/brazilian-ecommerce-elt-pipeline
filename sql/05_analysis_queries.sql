/* ============================================================
   ANÁLISIS ESTRATÉGICO DE NEGOCIO 
   ============================================================ */

USE ecommerce_project_sql;

/* Q1: ¿Cuál es la evolución diaria de los ingresos y la densidad de compras para identificar 
 * tendencias de ventas y la eficiencia del ticket promedio por día?
 * */

SELECT 
    month_start,
    gross_revenue AS ingresos_totales,
    total_orders AS numero_pedidos,
    ROUND(gross_revenue / total_orders, 2) AS ticket_medio_pedido
FROM vw_monthly_sales_kpi
ORDER BY month_start DESC;

/*Q2: ¿Cuáles son las 5 categorías con mayor volumen de ventas y cómo se relaciona su tracción 
 * operativa con la rentabilidad promedio por pedido?
 **/
SELECT 
    category,
    SUM(total_item_value) AS revenue_total,
    COUNT(order_item_pk) AS items_sold
FROM vw_order_items_enriched
GROUP BY category
ORDER BY revenue_total DESC
LIMIT 5;

/*Q3: Análisis de Pareto de Vendedores.
 * ¿Qué porcentaje de nuestros vendedores concentra el 80% de los ingresos totales y 
 * quiénes son los integrantes de este grupo de alto rendimiento?
 */
 WITH seller_rev AS (
    SELECT seller_id, SUM(total_item_value) AS revenue
    FROM vw_order_items_enriched
    GROUP BY seller_id
),
running_total AS (
    SELECT 
        seller_id,
        revenue,
        SUM(revenue) OVER (ORDER BY revenue DESC) AS cumulative_revenue,
        SUM(revenue) OVER () AS total_revenue
    FROM seller_rev
)
SELECT 
    seller_id,
    revenue,
    ROUND((cumulative_revenue / total_revenue) * 100, 2) AS pct_acumulado
FROM running_total
WHERE (cumulative_revenue / total_revenue) <= 0.81
ORDER BY revenue DESC;

/* Q4:¿Cuáles son los 3 estados donde nuestros clientes experimentan la logística más lenta y 
 * cómo se comparan estos tiempos con el promedio nacional?
 */
 WITH state_logistics AS (
    SELECT 
        customer_state,
        AVG(days_to_deliver) AS avg_days,
        COUNT(*) AS total_deliveries,
        RANK() OVER (ORDER BY AVG(days_to_deliver) DESC) AS rank_slowest
    FROM vw_logistic_performance lp
    JOIN dim_customers c ON lp.customer_id = c.customer_id
    GROUP BY customer_state
)
SELECT * FROM state_logistics WHERE rank_slowest <= 3;

/*Q5:¿En qué meses del año experimentamos las mayores aceleraciones o desaceleraciones en ventas, 
 * y cómo influye la estacionalidad en el flujo de caja actual?
 * */
WITH monthly_sales AS (
    SELECT month_start, SUM(total_item_value) AS monthly_revenue
    FROM vw_order_items_enriched
    GROUP BY month_start
)
SELECT 
    month_start,
    monthly_revenue,
    LAG(monthly_revenue) OVER (ORDER BY month_start) AS prev_month_revenue,
    ROUND(((monthly_revenue - LAG(monthly_revenue) OVER (ORDER BY month_start)) 
            / NULLIF(LAG(monthly_revenue) OVER (ORDER BY month_start), 0)) * 100, 2) AS growth_pct
FROM monthly_sales;

/*Q6:¿Aqué horas prefieren comprar los clientes?
 * */
SELECT 
    HOUR(order_purchase_timestamp) AS purchase_hour,
    COUNT(DISTINCT order_id) AS total_orders
FROM dim_orders
GROUP BY purchase_hour
ORDER BY total_orders DESC;

/*Q7:¿Cuál es el top 10 de clientes según su volumen de órdenes distintas y qué tan alejados están del promedio de 
 * compra de un cliente ocasional?
 * */
SELECT 
    customer_unique_id,
    COUNT(DISTINCT order_id) AS total_orders,
    SUM(total_item_value) AS total_spent
FROM vw_order_items_enriched
GROUP BY customer_unique_id
HAVING total_orders > 1
ORDER BY total_orders DESC
LIMIT 10;

/*Q8:¿En qué productos el envío representa un mayor peso sobre el precio?
 * */
SELECT 
    category,
    AVG(price) AS avg_price,
    AVG(freight_value) AS avg_freight,
    ROUND((AVG(freight_value) / AVG(price)) * 100, 2) AS freight_ratio_pct
FROM vw_order_items_enriched
GROUP BY category
ORDER BY freight_ratio_pct DESC
LIMIT 10;

/*Q9:Identificar pedidos marcados como entregados pero que no tienen fecha de entrega.
 * */
SELECT 
    order_status,
    COUNT(*) AS total_pedidos,
    SUM(CASE WHEN order_delivered_customer_date IS NULL THEN 1 ELSE 0 END) AS casos_sin_fecha_entrega
FROM dim_orders
WHERE order_status = 'delivered'
GROUP BY order_status;

