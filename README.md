# Proyecto de Análisis E-Commerce - Pipeline SQL

Este proyecto implementa un pipeline de datos ETL en SQL para el análisis de ventas de un marketplace e-commerce brasileño utilizando el dataset público de Olist. El objetivo es demostrar un flujo completo de procesamiento de datos desde la carga inicial hasta el análisis de negocio, utilizando MySQL como motor de base de datos.

---

## 1. Dataset Elegido

### Descripción del Dataset
Se utiliza el **dataset público de Olist**, disponible en Kaggle, que contiene datos reales de transacciones de un marketplace similar a Amazon en Brasil.

### Características Principales
- Período: Enero 2016 - Septiembre 2018 (2.5 años)
- Volumen: 100k clientes, 99k pedidos, 112k ítems, 32k productos, 3.6k vendedores

### Archivos de Datos (CSV)
7 archivos en `/data`: customers, orders, order_items, payments, products, sellers, translations.

---

## 2. Preguntas de Negocio

El proyecto aborda 9 preguntas clave de negocio que permiten insights sobre ventas, logística y comportamiento del cliente.

| Número | Pregunta | Categoría | Ubicación |
|--------|----------|-----------|-----------|
| **Q1** | Evolución mensual de ingresos y precio promedio | Ventas | Vista `vw_monthly_sales_kpi` |
| **Q2** | Top 5 categorías de productos por volumen de ventas | Productos | Consulta en `05_analysis_queries.sql` |
| **Q3** | Porcentaje de vendedores que generan el 80% de las ventas (principio de Pareto) | Vendedores | Consulta en `05_analysis_queries.sql` |
| **Q4** | Estados con mayor tiempo de entrega | Logística | Consulta en `05_analysis_queries.sql` |
| **Q5** | Meses con mayor variabilidad en ventas | Tendencias | Consulta en `05_analysis_queries.sql` |
| **Q6** | Horarios de mayor actividad de compra | Comportamiento | Consulta en `05_analysis_queries.sql` |
| **Q7** | Top 10 clientes por valor de compra | Clientes | Consulta en `05_analysis_queries.sql` |
| **Q8** | Categorías donde el costo de envío supera el precio del producto | Costos | Consulta en `05_analysis_queries.sql` |
| **Q9** | Pedidos marcados como entregados sin fecha de entrega real | Calidad de Datos | Consulta en `05_analysis_queries.sql` |

Estas consultas proporcionan métricas accionables para la toma de decisiones estratégicas.

---

## 3. Motor SQL Utilizado

### Base de Datos
**MySQL versión 8.0:** Se eligió por su robustez en el manejo de procedimientos almacenados, funciones personalizadas y triggers.
---

## 4. Estructura del Proyecto

### Organización de Archivos
```
proyecto_sql/
│
├── data/                              # Archivos fuente de datos
│   ├── olist_customers_dataset.csv
│   ├── olist_orders_dataset.csv
│   ├── olist_order_items_dataset.csv
│   ├── olist_order_payments_dataset.csv
│   ├── olist_products_dataset.csv
│   ├── olist_sellers_dataset.csv
│   └── product_category_name_translation.csv
│
└── sql/                               # Scripts SQL en orden de ejecución
    ├── 01_schema.sql                  # Creación de base de datos y tablas
    ├── 02_load_staging.sql            # Validación de carga de datos
    ├── 03_transform_core.sql          # Transformación y limpieza de datos
    ├── 04_semantic_view.sql           # Creación de vistas analíticas
    ├── 05_analysis_queries.sql        # Consultas de análisis de negocio
    ├── 06_quality_checks.sql          # Validaciones de calidad de datos
    └── 07_advanced.sql                # Funciones y procedimientos avanzados
```

### Arquitectura ETL
El pipeline sigue una arquitetura de **Capa de Datos**:
1. **Capa Staging**: Carga de datos crudos desde CSV a tablas temporales.
2. **Capa Core**: Transformación y limpieza de datos en tablas dimensionales y de hechos.
3. **Capa Semántica**: Vistas analíticas para facilitar consultas de negocio.

---

## 5. Supuestos y Limitaciones

### Supuestos del Modelo
- Los identificadores únicos siguen el formato de 32 caracteres alfanuméricos.
- Cada pedido corresponde a una única entrega.
- Los precios están expresados en Reales Brasileños (BRL).
- El período de datos se limita a 2016-2018.

### Limitaciones del Dataset y Proyecto
- **Cobertura temporal**: Solo 2.5 años de datos históricos.
- **Actualización**: Dataset estático sin capacidad de actualización automática.
- **Alcance geográfico**: Limitado a operaciones en Brasil.
---

## 6. Instrucciones de Reproducción
1. **Esquema:** Ejecutar 01_schema.sql para crear la base de datos.
2. **Carga:** Importar los CSV en las tablas stg_ (vía asistente de importación de DBeaver/Workbench).
3. **ETL:** Ejecutar 03_transform_core.sql y llamar al procedimiento: CALL sp_refresh_core(TRUE);.
4. **Análisis:** Ejecutar los scripts del 04 al 07 secuencialmente.

---

## 7. Checklist de Calidad de Datos
Se implementó una validación automática en el script 06_quality_checks.sql:
- [x] Integridad Referencial: Detección de "huérfanos" tras el LEFT JOIN (Caso de calidad detectado).
- [x] Unicidad: Comprobación de que no existen duplicados en las Dimensiones.
- [x] Consistencia: Validación de que los precios y fletes sean siempre mayores a cero (apoyado por un Trigger).
- [x] Conciliación: Cruce de totales entre la capa Staging y la capa Core.


---
