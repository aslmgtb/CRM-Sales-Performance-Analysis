-- =====================================================================
-- 02_cleaning.sql
-- Purpose : Profile the raw data, fix the problems found, and build the
--           clean table used for all analysis (sales_pipeline_clean).
-- Input   : sales_pipeline, accounts, products, sales_teams
-- Output  : sales_pipeline_clean
-- Run in the database CRM_SALES, in order: A (checks), B (fixes), C (clean table).
-- =====================================================================

-- ---------------------------------------------------------------------
-- A. PROFILING (checks only, nothing is changed)
-- ---------------------------------------------------------------------

-- A1. Blanks in each column of the pipeline
SELECT
    COUNT(*)                          AS total_rows,            -- 8,800
    COUNT(*) - COUNT(sales_agent)     AS missing_agent,         -- 0
    COUNT(*) - COUNT(product)         AS missing_product,       -- 0
    COUNT(*) - COUNT(account)         AS missing_account,       -- 1,425 (a real problem)
    COUNT(*) - COUNT(deal_stage)      AS missing_stage,         -- 0
    COUNT(*) - COUNT(engage_date)     AS missing_engage_date,   -- 500 (Prospecting deals: expected)
    COUNT(*) - COUNT(close_date)      AS missing_close_date,    -- 2,089 (open deals: expected)
    COUNT(*) - COUNT(close_value)     AS missing_close_value    -- 2,089 (open deals: expected)
FROM sales_pipeline;

-- A2. Deals by stage
SELECT deal_stage, COUNT(*) AS deals
FROM sales_pipeline
GROUP BY deal_stage
ORDER BY deals DESC;
-- expected: Won 4,238 | Lost 2,473 | Engaging 1,589 | Prospecting 500

-- A3. Duplicate deals
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT opportunity_id) AS unique_ids   -- both 8,800: no duplicates
FROM sales_pipeline;

-- A4. Names in the pipeline that do not exist in their lookup table.
--     A join would silently drop these rows. Blank accounts are excluded here.
SELECT 'product' AS column_name, s.product AS unmatched_value, COUNT(*) AS deals
FROM sales_pipeline s
LEFT JOIN products p ON s.product = p.product
WHERE p.product IS NULL
GROUP BY s.product
UNION ALL
SELECT 'sales_agent', s.sales_agent, COUNT(*)
FROM sales_pipeline s
LEFT JOIN sales_teams t ON s.sales_agent = t.sales_agent
WHERE t.sales_agent IS NULL
GROUP BY s.sales_agent
UNION ALL
SELECT 'account', s.account, COUNT(*)
FROM sales_pipeline s
LEFT JOIN accounts a ON s.account = a.account
WHERE a.account IS NULL AND s.account IS NOT NULL
GROUP BY s.account;
-- found before the fix: product "GTXPro", 1,480 deals (17%). After the fix: no rows.

-- A5. Sector names (look for a misspelling or two spellings of one sector)
SELECT sector, COUNT(*) AS companies
FROM accounts
GROUP BY sector
ORDER BY sector;
-- after the fix: 10 sectors, adding up to 85 companies

-- ---------------------------------------------------------------------
-- B. FIXES (safe to run twice: the second run changes nothing)
-- ---------------------------------------------------------------------

-- B1. Make the pipeline spelling match the products table
UPDATE sales_pipeline
SET product = 'GTX Pro'
WHERE product = 'GTXPro';

-- B2. Fix the misspelled sector in accounts.
--     Replace the text in the second quotes with the exact misspelling you found in A5
--     (or in accounts.csv), then remove the two dashes at the start of the line.
-- UPDATE accounts
-- SET sector = 'technology'
-- WHERE sector = 'PUT THE MISSPELLED VALUE HERE';

-- ---------------------------------------------------------------------
-- C. CLEAN TABLE (the raw tables stay as they are)
-- ---------------------------------------------------------------------
-- Changes made in the copy:
--   1. Blank accounts are labelled 'Unknown' (kept, not deleted).
--   2. sales_cycle_days = close_date - engage_date (only closed deals have both dates).

DROP TABLE IF EXISTS sales_pipeline_clean;

CREATE TABLE sales_pipeline_clean AS
SELECT
    opportunity_id,
    sales_agent,
    product,
    COALESCE(account, 'Unknown') AS account,
    deal_stage,
    engage_date,
    close_date,
    close_value,
    close_date - engage_date AS sales_cycle_days
FROM sales_pipeline;

-- C1. Check the clean table
SELECT COUNT(*)                                        AS total_rows,         -- 8,800
       COUNT(*) FILTER (WHERE account = 'Unknown')     AS unknown_accounts,   -- 1,425
       COUNT(sales_cycle_days)                         AS deals_with_cycle    -- 6,711 (closed deals)
FROM sales_pipeline_clean;

-- C2. Where the 'Unknown' accounts sit: all are open deals
SELECT deal_stage, COUNT(*) AS deals
FROM sales_pipeline_clean
WHERE account = 'Unknown'
GROUP BY deal_stage;
-- expected: Engaging 1,088 | Prospecting 337
-- Always LEFT JOIN accounts when using this table, or these deals disappear.
