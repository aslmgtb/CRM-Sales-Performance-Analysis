-- =====================================================================
-- 01_create_tables.sql
-- Project : CRM Sales Performance Analysis
-- Source  : Maven Analytics CRM Sales Opportunities (public domain, fictional)
-- Purpose : Create the four raw tables. Run once, in the database CRM_SALES.
--
-- After running this file, import each CSV with pgAdmin:
--   right-click the table > Import/Export Data > Import, format csv,
--   Header = on, Delimiter = ","
-- data_dictionary.csv is a reference file and is not imported.
--
-- No primary or foreign keys on purpose: the raw product names do not all
-- match the products table, so a foreign key would reject rows. The data is
-- loaded as it comes and fixed in 02_cleaning.sql.
-- =====================================================================

CREATE TABLE accounts (
    account           TEXT,
    sector            TEXT,
    year_established  INT,
    revenue           NUMERIC,   -- the customer company's own yearly revenue
    employees         INT,
    office_location   TEXT,
    subsidiary_of     TEXT
);

CREATE TABLE products (
    product      TEXT,
    series       TEXT,
    sales_price  NUMERIC         -- list price
);

CREATE TABLE sales_teams (
    sales_agent      TEXT,
    manager          TEXT,
    regional_office  TEXT
);

CREATE TABLE sales_pipeline (
    opportunity_id  TEXT,        -- one row per opportunity (deal)
    sales_agent     TEXT,
    product         TEXT,
    account         TEXT,
    deal_stage      TEXT,        -- Prospecting, Engaging, Won, Lost
    engage_date     DATE,
    close_date      DATE,
    close_value     NUMERIC      -- money earned; only Won deals have a value above 0
);

-- Check after importing: row counts
SELECT 'accounts' AS table_name, COUNT(*) AS row_count FROM accounts          -- expected 85
UNION ALL SELECT 'products',       COUNT(*) FROM products                      -- expected 7
UNION ALL SELECT 'sales_teams',    COUNT(*) FROM sales_teams                   -- expected 35
UNION ALL SELECT 'sales_pipeline', COUNT(*) FROM sales_pipeline;               -- expected 8,800
