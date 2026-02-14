# Superstore Data Warehouse - Star Schema Implementation

## 📊 Project Overview

This project implements a complete **Star Schema Data Warehouse** for the Superstore retail dataset. The dimensional model includes 5 dimension tables and 1 fact table, optimized for analytics and business intelligence queries.

---

## 🏗️ Star Schema Architecture

### Schema Type: **Star Schema** (Dimensional Model)

```
                    DIM_CUSTOMER (4,873)
                            |
                            |
    DIM_PRODUCT (10,292) --FACT_SALES (51,290)-- DIM_DATE (1,461)
                            |
                            |
                    DIM_GEOGRAPHY (3,812)
                            |
                    DIM_ORDER (25,035)
```

### Grain: **One row per order line item**

---

## 📋 Table Structures

### 1. **DIM_CUSTOMER** (Customer Dimension)

| Column       | Type    | Description              |
|--------------|---------|--------------------------|
| customer_key | INTEGER | Primary Key (Surrogate)  |
| customer_id  | TEXT    | Business Key (Natural)   |
| customer_name| TEXT    | Customer full name       |
| segment      | TEXT    | Customer segment         |

**Records:** 4,873 unique customers  
**Type:** Slowly Changing Dimension (SCD Type 1)

---

### 2. **DIM_PRODUCT** (Product Dimension)

| Column       | Type    | Description              |
|--------------|---------|--------------------------|
| product_key  | INTEGER | Primary Key (Surrogate)  |
| product_id   | TEXT    | Business Key (Natural)   |
| product_name | TEXT    | Product name             |
| category     | TEXT    | Product category         |
| sub_category | TEXT    | Product sub-category     |

**Records:** 10,292 unique products  
**Type:** Slowly Changing Dimension (SCD Type 1)  
**Hierarchy:** Category → Sub-Category → Product

---

### 3. **DIM_GEOGRAPHY** (Geography Dimension)

| Column        | Type    | Description              |
|---------------|---------|--------------------------|
| geography_key | INTEGER | Primary Key (Surrogate)  |
| country       | TEXT    | Country name             |
| state         | TEXT    | State/Province           |
| city          | TEXT    | City name                |
| region        | TEXT    | Sales region             |
| market        | TEXT    | Market segment           |

**Records:** 3,812 unique locations  
**Type:** Slowly Changing Dimension (SCD Type 1)  
**Hierarchy:** Country → State → City → Region

---

### 4. **DIM_DATE** (Date Dimension)

| Column       | Type    | Description              |
|--------------|---------|--------------------------|
| date_key     | INTEGER | Primary Key (YYYYMMDD)   |
| full_date    | DATE    | Full date                |
| year         | INTEGER | Year (2011-2014)         |
| quarter      | INTEGER | Quarter (1-4)            |
| month        | INTEGER | Month (1-12)             |
| month_name   | TEXT    | Month name               |
| day_of_month | INTEGER | Day of month             |
| day_name     | TEXT    | Day name                 |

**Records:** 1,461 dates (2011-01-01 to 2014-12-31)  
**Type:** Static Dimension  
**Key Format:** Integer (e.g., 20140615 for June 15, 2014)

---

### 5. **DIM_ORDER** (Order Dimension)

| Column        | Type    | Description              |
|---------------|---------|--------------------------|
| order_key     | INTEGER | Primary Key (Surrogate)  |
| order_id      | TEXT    | Business Key (Natural)   |
| order_priority| TEXT    | Order priority level     |
| ship_mode     | TEXT    | Shipping method          |

**Records:** 25,035 unique orders  
**Type:** Transaction Dimension

---

### 6. **FACT_SALES** (Sales Fact Table)

| Column          | Type    | Description              | Role      |
|-----------------|---------|--------------------------|-----------|
| sales_key       | INTEGER | Primary Key (Surrogate)  | Key       |
| customer_key    | INTEGER | FK to dim_customer       | FK        |
| product_key     | INTEGER | FK to dim_product        | FK        |
| geography_key   | INTEGER | FK to dim_geography      | FK        |
| order_date_key  | INTEGER | FK to dim_date           | FK        |
| order_key       | INTEGER | FK to dim_order          | FK        |
| row_id          | INTEGER | Degenerate dimension     | DD        |
| sales_amount    | REAL    | Revenue amount           | Measure   |
| profit_amount   | REAL    | Profit amount            | Measure   |
| quantity        | INTEGER | Units sold               | Measure   |
| discount_percent| REAL    | Discount applied         | Measure   |
| shipping_cost   | REAL    | Shipping cost            | Measure   |

**Records:** 51,290 transactions  
**Grain:** One row per order line item

---

## 🔑 Indexes Created

### Fact Table Indexes (Performance Optimization):

```sql
CREATE INDEX idx_fact_customer ON fact_sales(customer_key);
CREATE INDEX idx_fact_product ON fact_sales(product_key);
CREATE INDEX idx_fact_geography ON fact_sales(geography_key);
CREATE INDEX idx_fact_date ON fact_sales(order_date_key);
CREATE INDEX idx_fact_order ON fact_sales(order_key);
```

### Dimension Table Indexes:

```sql
CREATE INDEX idx_customer_id ON dim_customer(customer_id);
CREATE INDEX idx_product_id ON dim_product(product_id);
CREATE INDEX idx_date_full ON dim_date(full_date);
CREATE INDEX idx_order_id ON dim_order(order_id);
```

**Total Indexes:** 10 indexes for optimized join performance

---

## ✅ Data Validation Results

### 1. Record Count Validation

| Table              | Record Count | Status |
|--------------------|--------------|--------|
| superstore_staging | 51,290       | ✓      |
| fact_sales         | 51,290       | ✓      |
| dim_customer       | 4,873        | ✓      |
| dim_product        | 10,292       | ✓      |
| dim_geography      | 3,812        | ✓      |
| dim_date           | 1,461        | ✓      |
| dim_order          | 25,035       | ✓      |

**✓ VALIDATION PASSED:** Staging count (51,290) = Fact count (51,290)

### 2. Foreign Key Integrity Check

| Check                  | Orphaned Records | Status |
|------------------------|------------------|--------|
| Orphaned Customers     | 0                | ✓ PASS |
| Orphaned Products      | 0                | ✓ PASS |
| Orphaned Geographies   | 0                | ✓ PASS |
| Orphaned Dates         | 0                | ✓ PASS |
| Orphaned Orders        | 0                | ✓ PASS |

**✓ ALL FOREIGN KEY RELATIONSHIPS VALID**

### 3. Data Quality Checks

| Check               | Issues Found | Status |
|---------------------|--------------|--------|
| NULL Sales Amounts  | 0            | ✓ PASS |
| Negative Sales      | 0            | ✓ PASS |
| Zero Quantity       | 0            | ✓ PASS |
| NULL Customer Keys  | 0            | ✓ PASS |

**✓ DATA QUALITY: 100% CLEAN**

---

## 📊 Analytics Results

### 1. Sales by Product Category

| Category         | Orders | Units Sold | Total Sales   | Total Profit  | Profit Margin |
|------------------|--------|------------|---------------|---------------|---------------|
| Technology       | 8,354  | 35,176     | $4,744,691    | $663,779      | 13.99%        |
| Furniture        | 8,195  | 34,954     | $4,110,884    | $285,205      | 6.94%         |
| Office Supplies  | 19,003 | 108,182    | $3,787,330    | $518,474      | 13.69%        |

**Key Finding:** Technology dominates revenue, Furniture has lowest margin

---

### 2. Regional Performance

| Region         | Customers | Orders | Revenue      | Profit       | Rev/Customer |
|----------------|-----------|--------|--------------|--------------|--------------|
| Central        | 2,105     | 5,270  | $2,828,408   | $313,162     | $1,343.66    |
| South          | 1,745     | 3,270  | $1,600,960   | $140,356     | $917.46      |
| North          | 1,283     | 2,356  | $1,248,192   | $194,598     | $972.87      |
| Oceania        | 705       | 1,744  | $1,100,207   | $120,089     | $1,560.58    |
| Southeast Asia | 672       | 1,517  | $884,438     | $17,852      | $1,316.13    |

**Key Finding:** Central region leads in absolute revenue, Oceania has highest revenue per customer

---

### 3. Top 10 Customers by Revenue

| Customer Name    | Segment      | Region  | Orders | Lifetime Value | Profit    |
|------------------|--------------|---------|--------|----------------|-----------|
| Tamara Chand     | Corporate    | Central | 10     | $27,345        | $7,673    |
| Sean Miller      | Home Office  | South   | 3      | $23,778        | -$1,749   |
| Sanjit Chand     | Consumer     | Central | 9      | $15,673        | $6,517    |
| Raymond Buch     | Consumer     | West    | 2      | $14,345        | $6,807    |
| Adrian Barton    | Consumer     | Central | 9      | $14,258        | $5,741    |

**Key Finding:** Top 10 customers concentrated in Central region

---

### 4. Top 10 Products by Revenue

| Product Name                      | Category   | Times Sold | Units Sold | Revenue  | Profit   |
|-----------------------------------|------------|------------|------------|----------|----------|
| Apple Smart Phone, Full Size     | Technology | 51         | 171        | $86,936  | $5,922   |
| Cisco Smart Phone, Full Size     | Technology | 38         | 139        | $76,441  | $17,239  |
| Motorola Smart Phone, Full Size  | Technology | 38         | 134        | $73,159  | $17,027  |
| Nokia Smart Phone, Full Size     | Technology | 47         | 147        | $71,904  | $9,938   |
| Canon Copier Advanced            | Technology | 5          | 20         | $61,600  | $25,200  |

**Key Finding:** Smart phones dominate top products, high revenue concentration

---

## 🔍 Sample Star Schema Queries

### Query 1: Sales by Category and Region

```sql
SELECT 
    p.category,
    g.region,
    COUNT(DISTINCT f.order_key) AS orders,
    SUM(f.sales_amount) AS revenue,
    SUM(f.profit_amount) AS profit
FROM fact_sales f
INNER JOIN dim_product p ON f.product_key = p.product_key
INNER JOIN dim_geography g ON f.geography_key = g.geography_key
GROUP BY p.category, g.region
ORDER BY revenue DESC;
```

### Query 2: Monthly Sales Trend

```sql
SELECT 
    d.year,
    d.month,
    d.month_name,
    SUM(f.sales_amount) AS monthly_sales,
    SUM(f.profit_amount) AS monthly_profit
FROM fact_sales f
INNER JOIN dim_date d ON f.order_date_key = d.date_key
GROUP BY d.year, d.month, d.month_name
ORDER BY d.year, d.month;
```

### Query 3: Customer Lifetime Value

```sql
SELECT 
    c.customer_name,
    c.segment,
    COUNT(DISTINCT f.order_key) AS total_orders,
    SUM(f.sales_amount) AS lifetime_value,
    AVG(f.sales_amount) AS avg_order_value
FROM fact_sales f
INNER JOIN dim_customer c ON f.customer_key = c.customer_key
GROUP BY c.customer_name, c.segment
ORDER BY lifetime_value DESC;
```

---

## 📈 Star Schema Benefits

### 1. **Query Performance**
- Optimized for analytical queries
- Simple join paths (fact → dimensions)
- Indexed foreign keys for fast lookups
- Denormalized structure reduces complexity

### 2. **Business Intelligence**
- Easy to understand for business users
- Direct relationship between facts and dimensions
- Supports slicing and dicing data
- Ideal for BI tools (Tableau, Power BI)

### 3. **Maintainability**
- Clear separation of facts and dimensions
- Easy to add new dimensions
- Straightforward ETL process
- Simplified backup and recovery

### 4. **Scalability**
- Efficient storage with surrogate keys
- Partitioning strategies possible
- Aggregation tables can be added
- Supports incremental loads

---

## 🎯 Design Decisions

### Why Star Schema vs. Snowflake Schema?

**Star Schema Chosen Because:**
- ✓ Simpler query structure (fewer joins)
- ✓ Better query performance
- ✓ Easier for business users to understand
- ✓ Lower maintenance overhead
- ✓ Sufficient for this data volume

**Trade-offs:**
- ⚠ Some data redundancy in dimensions
- ⚠ Slightly larger storage footprint
- ✓ Acceptable for 50K facts and 20K dimension rows

### Surrogate Keys vs. Natural Keys

**Surrogate Keys Used Because:**
- ✓ Small integer keys (faster joins)
- ✓ Handle source system key changes
- ✓ Support slowly changing dimensions
- ✓ Unique across all systems
- ✓ Enable temporal tracking

---

## 📊 Summary Statistics

| Metric              | Value          |
|---------------------|----------------|
| **Total Revenue**   | $12,642,905    |
| **Total Profit**    | $1,467,457     |
| **Profit Margin**   | 11.61%         |
| **Total Orders**    | 25,035         |
| **Avg Order Value** | $505.01        |
| **Date Range**      | 2011-2014      |
| **Markets**         | 6 regions      |
| **Products**        | 10,292 SKUs    |
| **Customers**       | 4,873          |

---

## 📁 Exported Files

### CSV Analytics Exports:

1. **star_schema_category_analysis.csv** - Category performance metrics
2. **star_schema_regional_performance.csv** - Regional sales analysis
3. **star_schema_monthly_trend.csv** - Monthly sales trends
4. **star_schema_top_customers.csv** - Top 10 customers by revenue
5. **star_schema_top_products.csv** - Top 10 products by revenue

### Diagrams:

1. **star_schema_diagram.png** - Complete star schema visualization
2. **star_schema_er_diagram.png** - Entity-relationship diagram

### Database:

1. **superstore_warehouse.db** - Complete SQLite database with star schema
2. **superstore_star_schema.sql** - Full SQL implementation script

---

## 🔧 Technical Implementation

### Technologies Used:

- **Database:** SQLite 3.x (portable) / PostgreSQL (recommended for production)
- **ETL Tool:** Python 3.x with pandas
- **Visualization:** Matplotlib for diagrams
- **SQL Standard:** ANSI SQL with SQLite/PostgreSQL extensions

### ETL Process:

1. **Extract:** Load CSV data into staging table
2. **Transform:** 
   - Create dimension tables with surrogate keys
   - Generate date dimension calendar
   - Validate data quality
3. **Load:**
   - Insert distinct values into dimensions
   - Map foreign keys in fact table
   - Create indexes for performance
4. **Validate:**
   - Verify record counts
   - Check referential integrity
   - Validate data quality

---

## 🚀 How to Use This Data Warehouse

### 1. Connect to Database

```python
import sqlite3
conn = sqlite3.connect('superstore_warehouse.db')
```

### 2. Run Analytical Queries

```python
import pandas as pd

query = """
SELECT 
    p.category,
    SUM(f.sales_amount) AS revenue
FROM fact_sales f
INNER JOIN dim_product p ON f.product_key = p.product_key
GROUP BY p.category
"""

results = pd.read_sql_query(query, conn)
print(results)
```

### 3. Create Reports

- Connect BI tools (Tableau, Power BI, Looker)
- Build dashboards using star schema
- Create automated reports
- Perform ad-hoc analysis

---

## 📋 Checklist - All Requirements Met

- [x] **1. Identify fact and dimensions** - Sales fact, 5 dimensions
- [x] **2. Create dimension tables with PKs** - All 5 dimensions created
- [x] **3. Create fact table with FKs** - Fact table with 5 foreign keys
- [x] **4. Insert distinct values** - All dimensions populated
- [x] **5. Insert transactions with mapped IDs** - 51,290 facts loaded
- [x] **6. Create indexes on join keys** - 10 indexes created
- [x] **7. Run analytics queries** - 5+ analytical queries executed
- [x] **8. Validate record counts & keys** - All validations passed
- [x] **9. Export star schema diagram** - 2 diagrams created

---

## 🎓 Star Schema Best Practices

### Implemented in This Project:

1. ✓ **Surrogate Keys** - Integer keys in all dimensions
2. ✓ **Date Dimension** - Pre-populated calendar table
3. ✓ **Fact Grain** - Clearly defined (order line item)
4. ✓ **Indexes** - All foreign keys indexed
5. ✓ **Validation** - Comprehensive data quality checks
6. ✓ **Documentation** - Complete schema documentation
7. ✓ **Naming Convention** - Consistent table/column names
8. ✓ **Referential Integrity** - FK constraints enforced

---

## 🔮 Future Enhancements

### Potential Improvements:

1. **Slowly Changing Dimensions**
   - Implement SCD Type 2 for customer changes
   - Track product category changes over time

2. **Aggregate Tables**
   - Create monthly aggregate fact table
   - Build product category aggregates

3. **Additional Dimensions**
   - Add employee dimension (sales rep)
   - Create promotion dimension
   - Add payment method dimension

4. **Advanced Features**
   - Implement fact table partitioning by date
   - Add data quality flags
   - Create audit dimension

5. **Performance Optimization**
   - Materialized views for common queries
   - Columnstore indexes (if using SQL Server)
   - Query result caching

---

## 👤 Author

Data Warehouse Architect  
Date: 2024

---

## 📄 License

Educational and Business Intelligence Analysis

---

**Project Status:** ✅ Complete  
**Schema Type:** Star Schema (Dimensional Model)  
**Fact Tables:** 1 (Sales)  
**Dimension Tables:** 5 (Customer, Product, Geography, Date, Order)  
**Total Records:** 51,290 transactions  
**Validation:** 100% integrity verified  

---

*End of Documentation*
