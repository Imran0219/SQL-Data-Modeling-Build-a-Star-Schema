-- ================================================================
-- SUPERSTORE DATA WAREHOUSE - STAR SCHEMA IMPLEMENTATION
-- Dimensional Modeling & ETL Process
-- Database: Superstore Retail Analytics
-- Schema Type: Star Schema
-- Author: Data Warehouse Architect
-- Date: 2024
-- ================================================================

-- ================================================================
-- SECTION 1: DROP EXISTING TABLES (IF ANY)
-- ================================================================

DROP TABLE IF EXISTS fact_sales;
DROP TABLE IF EXISTS dim_customer;
DROP TABLE IF EXISTS dim_product;
DROP TABLE IF EXISTS dim_geography;
DROP TABLE IF EXISTS dim_date;
DROP TABLE IF EXISTS dim_order;

-- ================================================================
-- SECTION 2: CREATE DIMENSION TABLES WITH PRIMARY KEYS
-- ================================================================

-- Dimension Table 1: Customer Dimension
-- Contains customer-related attributes
-- Type: Slowly Changing Dimension (SCD Type 1)

CREATE TABLE dim_customer (
    customer_key INTEGER PRIMARY KEY AUTOINCREMENT,
    customer_id VARCHAR(50) NOT NULL UNIQUE,
    customer_name VARCHAR(100) NOT NULL,
    segment VARCHAR(50),
    created_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_customer_id (customer_id)
);

COMMENT ON TABLE dim_customer IS 'Customer dimension containing customer demographic information';

-- Dimension Table 2: Product Dimension
-- Contains product hierarchy and attributes
-- Type: Slowly Changing Dimension (SCD Type 1)

CREATE TABLE dim_product (
    product_key INTEGER PRIMARY KEY AUTOINCREMENT,
    product_id VARCHAR(50) NOT NULL UNIQUE,
    product_name TEXT NOT NULL,
    category VARCHAR(50),
    sub_category VARCHAR(50),
    created_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_product_id (product_id)
);

COMMENT ON TABLE dim_product IS 'Product dimension with category hierarchy';

-- Dimension Table 3: Geography Dimension
-- Contains location hierarchy (Country > State > City > Region)
-- Type: Slowly Changing Dimension (SCD Type 1)

CREATE TABLE dim_geography (
    geography_key INTEGER PRIMARY KEY AUTOINCREMENT,
    country VARCHAR(100),
    state VARCHAR(100),
    city VARCHAR(100),
    region VARCHAR(50),
    market VARCHAR(50),
    postal_code VARCHAR(20),
    created_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (country, state, city),
    INDEX idx_region (region),
    INDEX idx_country (country),
    INDEX idx_city (city)
);

COMMENT ON TABLE dim_geography IS 'Geographic dimension with location hierarchy';

-- Dimension Table 4: Date Dimension
-- Pre-populated with all dates in range
-- Type: Static Dimension (rarely changes)

CREATE TABLE dim_date (
    date_key INTEGER PRIMARY KEY,
    full_date DATE NOT NULL UNIQUE,
    year INTEGER NOT NULL,
    quarter INTEGER NOT NULL,
    month INTEGER NOT NULL,
    month_name VARCHAR(20),
    week_of_year INTEGER,
    day_of_month INTEGER,
    day_of_week INTEGER,
    day_name VARCHAR(20),
    is_weekend INTEGER,
    is_holiday INTEGER DEFAULT 0,
    fiscal_year INTEGER,
    fiscal_quarter INTEGER,
    INDEX idx_full_date (full_date),
    INDEX idx_year_month (year, month)
);

COMMENT ON TABLE dim_date IS 'Date dimension with calendar attributes';

-- Dimension Table 5: Order Dimension
-- Contains order-level attributes
-- Type: Transaction Dimension

CREATE TABLE dim_order (
    order_key INTEGER PRIMARY KEY AUTOINCREMENT,
    order_id VARCHAR(50) NOT NULL UNIQUE,
    order_priority VARCHAR(20),
    ship_mode VARCHAR(50),
    ship_date DATE,
    created_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_order_id (order_id)
);

COMMENT ON TABLE dim_order IS 'Order dimension with shipping attributes';

-- ================================================================
-- SECTION 3: CREATE FACT TABLE WITH FOREIGN KEYS
-- ================================================================

-- Fact Table: Sales Fact
-- Contains transactional data with foreign keys to dimensions
-- Grain: One row per order line item

CREATE TABLE fact_sales (
    sales_key INTEGER PRIMARY KEY AUTOINCREMENT,
    
    -- Foreign Keys (Dimensional References)
    customer_key INTEGER NOT NULL,
    product_key INTEGER NOT NULL,
    geography_key INTEGER NOT NULL,
    order_date_key INTEGER NOT NULL,
    ship_date_key INTEGER,
    order_key INTEGER NOT NULL,
    
    -- Degenerate Dimensions (Transaction Identifiers)
    row_id INTEGER,
    order_id VARCHAR(50),
    
    -- Measures (Numeric Facts)
    sales_amount DECIMAL(12,2) NOT NULL,
    profit_amount DECIMAL(12,2),
    quantity INTEGER NOT NULL,
    discount_percent DECIMAL(5,2),
    shipping_cost DECIMAL(10,2),
    
    -- Derived Measures
    cost_amount DECIMAL(12,2),
    revenue_after_discount DECIMAL(12,2),
    profit_margin_percent DECIMAL(5,2),
    
    -- Audit Fields
    created_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Foreign Key Constraints
    FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key),
    FOREIGN KEY (product_key) REFERENCES dim_product(product_key),
    FOREIGN KEY (geography_key) REFERENCES dim_geography(geography_key),
    FOREIGN KEY (order_date_key) REFERENCES dim_date(date_key),
    FOREIGN KEY (ship_date_key) REFERENCES dim_date(date_key),
    FOREIGN KEY (order_key) REFERENCES dim_order(order_key)
);

COMMENT ON TABLE fact_sales IS 'Sales fact table with granularity at order line level';

-- ================================================================
-- SECTION 4: CREATE INDEXES ON FACT TABLE JOIN KEYS
-- ================================================================

-- Foreign Key Indexes for optimized joins
CREATE INDEX idx_fact_customer ON fact_sales(customer_key);
CREATE INDEX idx_fact_product ON fact_sales(product_key);
CREATE INDEX idx_fact_geography ON fact_sales(geography_key);
CREATE INDEX idx_fact_order_date ON fact_sales(order_date_key);
CREATE INDEX idx_fact_ship_date ON fact_sales(ship_date_key);
CREATE INDEX idx_fact_order ON fact_sales(order_key);

-- Composite indexes for common query patterns
CREATE INDEX idx_fact_date_customer ON fact_sales(order_date_key, customer_key);
CREATE INDEX idx_fact_date_product ON fact_sales(order_date_key, product_key);
CREATE INDEX idx_fact_product_geography ON fact_sales(product_key, geography_key);

-- Index on order_id for lookup queries
CREATE INDEX idx_fact_order_id ON fact_sales(order_id);

-- ================================================================
-- SECTION 5: INSERT DATA INTO DIMENSION TABLES
-- ================================================================

-- 5.1: Populate Customer Dimension
INSERT INTO dim_customer (customer_id, customer_name, segment)
SELECT DISTINCT 
    Customer_ID,
    Customer_Name,
    Segment
FROM superstore_staging
ORDER BY Customer_ID;

-- Verify customer dimension load
SELECT 'dim_customer' AS table_name, COUNT(*) AS record_count FROM dim_customer;

-- 5.2: Populate Product Dimension
INSERT INTO dim_product (product_id, product_name, category, sub_category)
SELECT DISTINCT 
    Product_ID,
    Product_Name,
    Category,
    Sub_Category
FROM superstore_staging
ORDER BY Product_ID;

-- Verify product dimension load
SELECT 'dim_product' AS table_name, COUNT(*) AS record_count FROM dim_product;

-- 5.3: Populate Geography Dimension
INSERT INTO dim_geography (country, state, city, region, market)
SELECT DISTINCT 
    Country,
    State,
    City,
    Region,
    Market
FROM superstore_staging
ORDER BY Country, State, City;

-- Verify geography dimension load
SELECT 'dim_geography' AS table_name, COUNT(*) AS record_count FROM dim_geography;

-- 5.4: Populate Date Dimension
-- Generate all dates from 2011-01-01 to 2014-12-31
WITH RECURSIVE date_series AS (
    SELECT DATE('2011-01-01') AS full_date
    UNION ALL
    SELECT DATE(full_date, '+1 day')
    FROM date_series
    WHERE full_date < DATE('2014-12-31')
)
INSERT INTO dim_date (
    date_key,
    full_date,
    year,
    quarter,
    month,
    month_name,
    week_of_year,
    day_of_month,
    day_of_week,
    day_name,
    is_weekend,
    fiscal_year,
    fiscal_quarter
)
SELECT 
    CAST(strftime('%Y%m%d', full_date) AS INTEGER) AS date_key,
    full_date,
    CAST(strftime('%Y', full_date) AS INTEGER) AS year,
    CASE 
        WHEN CAST(strftime('%m', full_date) AS INTEGER) BETWEEN 1 AND 3 THEN 1
        WHEN CAST(strftime('%m', full_date) AS INTEGER) BETWEEN 4 AND 6 THEN 2
        WHEN CAST(strftime('%m', full_date) AS INTEGER) BETWEEN 7 AND 9 THEN 3
        ELSE 4
    END AS quarter,
    CAST(strftime('%m', full_date) AS INTEGER) AS month,
    CASE CAST(strftime('%m', full_date) AS INTEGER)
        WHEN 1 THEN 'January'
        WHEN 2 THEN 'February'
        WHEN 3 THEN 'March'
        WHEN 4 THEN 'April'
        WHEN 5 THEN 'May'
        WHEN 6 THEN 'June'
        WHEN 7 THEN 'July'
        WHEN 8 THEN 'August'
        WHEN 9 THEN 'September'
        WHEN 10 THEN 'October'
        WHEN 11 THEN 'November'
        WHEN 12 THEN 'December'
    END AS month_name,
    CAST(strftime('%W', full_date) AS INTEGER) AS week_of_year,
    CAST(strftime('%d', full_date) AS INTEGER) AS day_of_month,
    CAST(strftime('%w', full_date) AS INTEGER) AS day_of_week,
    CASE CAST(strftime('%w', full_date) AS INTEGER)
        WHEN 0 THEN 'Sunday'
        WHEN 1 THEN 'Monday'
        WHEN 2 THEN 'Tuesday'
        WHEN 3 THEN 'Wednesday'
        WHEN 4 THEN 'Thursday'
        WHEN 5 THEN 'Friday'
        WHEN 6 THEN 'Saturday'
    END AS day_name,
    CASE 
        WHEN CAST(strftime('%w', full_date) AS INTEGER) IN (0, 6) THEN 1
        ELSE 0
    END AS is_weekend,
    CAST(strftime('%Y', full_date) AS INTEGER) AS fiscal_year,
    CASE 
        WHEN CAST(strftime('%m', full_date) AS INTEGER) BETWEEN 1 AND 3 THEN 1
        WHEN CAST(strftime('%m', full_date) AS INTEGER) BETWEEN 4 AND 6 THEN 2
        WHEN CAST(strftime('%m', full_date) AS INTEGER) BETWEEN 7 AND 9 THEN 3
        ELSE 4
    END AS fiscal_quarter
FROM date_series;

-- Verify date dimension load
SELECT 'dim_date' AS table_name, COUNT(*) AS record_count FROM dim_date;

-- 5.5: Populate Order Dimension
INSERT INTO dim_order (order_id, order_priority, ship_mode, ship_date)
SELECT DISTINCT 
    Order_ID,
    Order_Priority,
    Ship_Mode,
    DATE(Ship_Date)
FROM superstore_staging
ORDER BY Order_ID;

-- Verify order dimension load
SELECT 'dim_order' AS table_name, COUNT(*) AS record_count FROM dim_order;

-- ================================================================
-- SECTION 6: INSERT DATA INTO FACT TABLE
-- ================================================================

-- Load fact table with foreign key mappings
INSERT INTO fact_sales (
    customer_key,
    product_key,
    geography_key,
    order_date_key,
    ship_date_key,
    order_key,
    row_id,
    order_id,
    sales_amount,
    profit_amount,
    quantity,
    discount_percent,
    shipping_cost,
    cost_amount,
    revenue_after_discount,
    profit_margin_percent
)
SELECT 
    c.customer_key,
    p.product_key,
    g.geography_key,
    d_order.date_key AS order_date_key,
    d_ship.date_key AS ship_date_key,
    o.order_key,
    s.Row_ID,
    s.Order_ID,
    s.Sales,
    s.Profit,
    s.Quantity,
    s.Discount * 100,
    s.Shipping_Cost,
    s.Sales - s.Profit AS cost_amount,
    s.Sales * (1 - s.Discount) AS revenue_after_discount,
    CASE 
        WHEN s.Sales > 0 THEN ROUND((s.Profit / s.Sales) * 100, 2)
        ELSE 0
    END AS profit_margin_percent
FROM superstore_staging s
INNER JOIN dim_customer c ON s.Customer_ID = c.customer_id
INNER JOIN dim_product p ON s.Product_ID = p.product_id
INNER JOIN dim_geography g ON s.Country = g.country 
    AND s.State = g.state 
    AND s.City = g.city
INNER JOIN dim_date d_order ON DATE(s.Order_Date) = d_order.full_date
LEFT JOIN dim_date d_ship ON DATE(s.Ship_Date) = d_ship.full_date
INNER JOIN dim_order o ON s.Order_ID = o.order_id;

-- Verify fact table load
SELECT 'fact_sales' AS table_name, COUNT(*) AS record_count FROM fact_sales;

-- ================================================================
-- SECTION 7: DATA VALIDATION QUERIES
-- ================================================================

-- 7.1: Validate Record Counts Match
SELECT 
    'Source vs Fact Table Count Validation' AS validation_type,
    (SELECT COUNT(*) FROM superstore_staging) AS source_count,
    (SELECT COUNT(*) FROM fact_sales) AS fact_count,
    CASE 
        WHEN (SELECT COUNT(*) FROM superstore_staging) = (SELECT COUNT(*) FROM fact_sales)
        THEN 'PASS ✓'
        ELSE 'FAIL ✗'
    END AS status;

-- 7.2: Check for Missing Foreign Key Matches
-- Check for orphaned customers
SELECT 
    'Orphaned Customers Check' AS check_type,
    COUNT(*) AS orphan_count
FROM superstore_staging s
LEFT JOIN dim_customer c ON s.Customer_ID = c.customer_id
WHERE c.customer_key IS NULL;

-- Check for orphaned products
SELECT 
    'Orphaned Products Check' AS check_type,
    COUNT(*) AS orphan_count
FROM superstore_staging s
LEFT JOIN dim_product p ON s.Product_ID = p.product_id
WHERE p.product_key IS NULL;

-- Check for orphaned geography records
SELECT 
    'Orphaned Geography Check' AS check_type,
    COUNT(*) AS orphan_count
FROM superstore_staging s
LEFT JOIN dim_geography g ON s.Country = g.country 
    AND s.State = g.state 
    AND s.City = g.city
WHERE g.geography_key IS NULL;

-- Check for orphaned dates
SELECT 
    'Orphaned Order Dates Check' AS check_type,
    COUNT(*) AS orphan_count
FROM superstore_staging s
LEFT JOIN dim_date d ON DATE(s.Order_Date) = d.full_date
WHERE d.date_key IS NULL;

-- 7.3: Dimension Table Row Counts
SELECT 
    'dim_customer' AS dimension_table,
    COUNT(*) AS row_count,
    MIN(customer_key) AS min_key,
    MAX(customer_key) AS max_key
FROM dim_customer
UNION ALL
SELECT 
    'dim_product',
    COUNT(*),
    MIN(product_key),
    MAX(product_key)
FROM dim_product
UNION ALL
SELECT 
    'dim_geography',
    COUNT(*),
    MIN(geography_key),
    MAX(geography_key)
FROM dim_geography
UNION ALL
SELECT 
    'dim_date',
    COUNT(*),
    MIN(date_key),
    MAX(date_key)
FROM dim_date
UNION ALL
SELECT 
    'dim_order',
    COUNT(*),
    MIN(order_key),
    MAX(order_key)
FROM dim_order
UNION ALL
SELECT 
    'fact_sales',
    COUNT(*),
    MIN(sales_key),
    MAX(sales_key)
FROM fact_sales;

-- 7.4: Fact Table Data Quality Checks
SELECT 
    'Null Sales Amount' AS check_name,
    COUNT(*) AS issue_count
FROM fact_sales
WHERE sales_amount IS NULL
UNION ALL
SELECT 
    'Negative Sales Amount',
    COUNT(*)
FROM fact_sales
WHERE sales_amount < 0
UNION ALL
SELECT 
    'Null Customer Key',
    COUNT(*)
FROM fact_sales
WHERE customer_key IS NULL
UNION ALL
SELECT 
    'Null Product Key',
    COUNT(*)
FROM fact_sales
WHERE product_key IS NULL;

-- ================================================================
-- SECTION 8: STAR SCHEMA ANALYTICS QUERIES
-- ================================================================

-- Query 1: Sales by Product Category (Star Schema Join)
SELECT 
    p.category,
    p.sub_category,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS total_units_sold,
    ROUND(SUM(f.sales_amount), 2) AS total_sales,
    ROUND(SUM(f.profit_amount), 2) AS total_profit,
    ROUND(AVG(f.profit_margin_percent), 2) AS avg_profit_margin
FROM fact_sales f
INNER JOIN dim_product p ON f.product_key = p.product_key
GROUP BY p.category, p.sub_category
ORDER BY total_sales DESC;

-- Query 2: Sales by Customer Segment and Region
SELECT 
    c.segment,
    g.region,
    COUNT(DISTINCT f.customer_key) AS unique_customers,
    COUNT(DISTINCT f.order_id) AS total_orders,
    ROUND(SUM(f.sales_amount), 2) AS total_sales,
    ROUND(SUM(f.profit_amount), 2) AS total_profit,
    ROUND(SUM(f.sales_amount) / COUNT(DISTINCT f.customer_key), 2) AS sales_per_customer
FROM fact_sales f
INNER JOIN dim_customer c ON f.customer_key = c.customer_key
INNER JOIN dim_geography g ON f.geography_key = g.geography_key
GROUP BY c.segment, g.region
ORDER BY total_sales DESC;

-- Query 3: Monthly Sales Trend Analysis
SELECT 
    d.year,
    d.month,
    d.month_name,
    COUNT(DISTINCT f.order_id) AS orders,
    ROUND(SUM(f.sales_amount), 2) AS total_sales,
    ROUND(SUM(f.profit_amount), 2) AS total_profit,
    ROUND(AVG(f.sales_amount), 2) AS avg_order_value
FROM fact_sales f
INNER JOIN dim_date d ON f.order_date_key = d.date_key
GROUP BY d.year, d.month, d.month_name
ORDER BY d.year, d.month;

-- Query 4: Top 10 Customers by Sales
SELECT 
    c.customer_name,
    c.segment,
    g.country,
    g.region,
    COUNT(DISTINCT f.order_id) AS total_orders,
    ROUND(SUM(f.sales_amount), 2) AS total_sales,
    ROUND(SUM(f.profit_amount), 2) AS total_profit,
    ROUND(AVG(f.sales_amount), 2) AS avg_order_value
FROM fact_sales f
INNER JOIN dim_customer c ON f.customer_key = c.customer_key
INNER JOIN dim_geography g ON f.geography_key = g.geography_key
GROUP BY c.customer_name, c.segment, g.country, g.region
ORDER BY total_sales DESC
LIMIT 10;

-- Query 5: Top 10 Products by Revenue
SELECT 
    p.product_name,
    p.category,
    p.sub_category,
    COUNT(*) AS times_ordered,
    SUM(f.quantity) AS total_quantity,
    ROUND(SUM(f.sales_amount), 2) AS total_revenue,
    ROUND(SUM(f.profit_amount), 2) AS total_profit,
    ROUND(AVG(f.profit_margin_percent), 2) AS avg_margin
FROM fact_sales f
INNER JOIN dim_product p ON f.product_key = p.product_key
GROUP BY p.product_name, p.category, p.sub_category
ORDER BY total_revenue DESC
LIMIT 10;

-- Query 6: Regional Performance Dashboard
SELECT 
    g.region,
    g.market,
    COUNT(DISTINCT f.customer_key) AS customers,
    COUNT(DISTINCT f.order_id) AS orders,
    SUM(f.quantity) AS units_sold,
    ROUND(SUM(f.sales_amount), 2) AS revenue,
    ROUND(SUM(f.profit_amount), 2) AS profit,
    ROUND((SUM(f.profit_amount) / SUM(f.sales_amount)) * 100, 2) AS profit_margin_pct,
    ROUND(SUM(f.sales_amount) / COUNT(DISTINCT f.order_id), 2) AS avg_order_value
FROM fact_sales f
INNER JOIN dim_geography g ON f.geography_key = g.geography_key
GROUP BY g.region, g.market
ORDER BY revenue DESC;

-- Query 7: Quarterly Performance Analysis
SELECT 
    d.year,
    d.quarter,
    p.category,
    COUNT(DISTINCT f.order_id) AS orders,
    ROUND(SUM(f.sales_amount), 2) AS sales,
    ROUND(SUM(f.profit_amount), 2) AS profit,
    ROUND(AVG(f.discount_percent), 2) AS avg_discount_pct
FROM fact_sales f
INNER JOIN dim_date d ON f.order_date_key = d.date_key
INNER JOIN dim_product p ON f.product_key = p.product_key
GROUP BY d.year, d.quarter, p.category
ORDER BY d.year, d.quarter, sales DESC;

-- Query 8: Shipping Analysis
SELECT 
    o.ship_mode,
    COUNT(DISTINCT f.order_id) AS total_orders,
    ROUND(AVG(f.shipping_cost), 2) AS avg_shipping_cost,
    ROUND(SUM(f.shipping_cost), 2) AS total_shipping_cost,
    ROUND(AVG(JULIANDAY(ds.full_date) - JULIANDAY(do.full_date)), 1) AS avg_days_to_ship
FROM fact_sales f
INNER JOIN dim_order o ON f.order_key = o.order_key
INNER JOIN dim_date do ON f.order_date_key = do.date_key
INNER JOIN dim_date ds ON f.ship_date_key = ds.date_key
GROUP BY o.ship_mode
ORDER BY total_orders DESC;

-- Query 9: Customer Lifetime Value Analysis (Complex Multi-Join)
SELECT 
    c.customer_name,
    c.segment,
    g.region,
    COUNT(DISTINCT f.order_id) AS lifetime_orders,
    MIN(d.full_date) AS first_order_date,
    MAX(d.full_date) AS last_order_date,
    ROUND(JULIANDAY(MAX(d.full_date)) - JULIANDAY(MIN(d.full_date)), 0) AS customer_lifespan_days,
    ROUND(SUM(f.sales_amount), 2) AS lifetime_value,
    ROUND(SUM(f.profit_amount), 2) AS lifetime_profit,
    ROUND(AVG(f.sales_amount), 2) AS avg_order_value,
    ROUND(SUM(f.sales_amount) / COUNT(DISTINCT f.order_id), 2) AS calculated_aov
FROM fact_sales f
INNER JOIN dim_customer c ON f.customer_key = c.customer_key
INNER JOIN dim_geography g ON f.geography_key = g.geography_key
INNER JOIN dim_date d ON f.order_date_key = d.date_key
GROUP BY c.customer_name, c.segment, g.region
HAVING lifetime_orders >= 10
ORDER BY lifetime_value DESC
LIMIT 20;

-- Query 10: Product Performance by Region (Complex Analysis)
SELECT 
    p.category,
    p.product_name,
    g.region,
    COUNT(*) AS times_ordered,
    SUM(f.quantity) AS units_sold,
    ROUND(SUM(f.sales_amount), 2) AS revenue,
    ROUND(SUM(f.profit_amount), 2) AS profit,
    ROUND((SUM(f.profit_amount) / SUM(f.sales_amount)) * 100, 2) AS margin_pct
FROM fact_sales f
INNER JOIN dim_product p ON f.product_key = p.product_key
INNER JOIN dim_geography g ON f.geography_key = g.geography_key
GROUP BY p.category, p.product_name, g.region
HAVING revenue > 1000
ORDER BY p.category, revenue DESC
LIMIT 50;

-- ================================================================
-- SECTION 9: PERFORMANCE STATISTICS
-- ================================================================

-- Query performance analysis
EXPLAIN QUERY PLAN
SELECT 
    p.category,
    SUM(f.sales_amount) AS total_sales
FROM fact_sales f
INNER JOIN dim_product p ON f.product_key = p.product_key
GROUP BY p.category;

-- Index usage verification
SELECT 
    name AS index_name,
    tbl_name AS table_name
FROM sqlite_master
WHERE type = 'index'
  AND tbl_name IN ('fact_sales', 'dim_customer', 'dim_product', 'dim_geography', 'dim_date', 'dim_order')
ORDER BY tbl_name, name;

-- ================================================================
-- SECTION 10: SUMMARY STATISTICS
-- ================================================================

SELECT 
    'Star Schema Summary' AS metric,
    '--------------------' AS value
UNION ALL
SELECT 
    'Total Fact Records',
    CAST(COUNT(*) AS TEXT)
FROM fact_sales
UNION ALL
SELECT 
    'Total Customers',
    CAST(COUNT(*) AS TEXT)
FROM dim_customer
UNION ALL
SELECT 
    'Total Products',
    CAST(COUNT(*) AS TEXT)
FROM dim_product
UNION ALL
SELECT 
    'Total Geographies',
    CAST(COUNT(*) AS TEXT)
FROM dim_geography
UNION ALL
SELECT 
    'Total Dates',
    CAST(COUNT(*) AS TEXT)
FROM dim_date
UNION ALL
SELECT 
    'Total Orders',
    CAST(COUNT(*) AS TEXT)
FROM dim_order
UNION ALL
SELECT 
    'Total Revenue',
    '$' || CAST(ROUND(SUM(sales_amount), 2) AS TEXT)
FROM fact_sales
UNION ALL
SELECT 
    'Total Profit',
    '$' || CAST(ROUND(SUM(profit_amount), 2) AS TEXT)
FROM fact_sales;

-- ================================================================
-- END OF STAR SCHEMA IMPLEMENTATION
-- Schema Type: Star Schema (Dimensional Model)
-- Fact Tables: 1 (fact_sales)
-- Dimension Tables: 5 (customer, product, geography, date, order)
-- Total Indexes: 15+
-- Grain: Order Line Item
-- ================================================================
