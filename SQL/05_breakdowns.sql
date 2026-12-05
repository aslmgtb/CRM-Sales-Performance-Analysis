-- =====================================================================
-- 05_breakdowns.sql
-- Purpose : The same metrics for each cut of the business: manager, region,
--           product and sector. Every query has the same columns.
-- Input   : sales_pipeline_clean, sales_teams, products, accounts
-- Rules   :
--   * LEFT JOIN from the table that lists every group, so no group disappears.
--   * Count opportunity_id (not *) so an empty group shows 0 deals, not 1.
--   * NULLIF(x, 0) avoids division by zero; a group with no closed deals has no win rate.
-- Checks for every table: total deals 8,800 | won 4,238 | revenue 10,005,534 | open pipeline 4,966,215
-- =====================================================================

-- 1. BY MANAGER (6 rows)
SELECT st.manager,
       COUNT(s.opportunity_id) AS total_deals,
       COUNT(*) FILTER (WHERE s.deal_stage IN ('Won','Lost')) AS closed_deals,
       COUNT(*) FILTER (WHERE s.deal_stage = 'Won')  AS won_deals,
       COUNT(*) FILTER (WHERE s.deal_stage = 'Lost') AS lost_deals,
       ROUND(COUNT(*) FILTER (WHERE s.deal_stage = 'Won') * 100.0
             / NULLIF(COUNT(*) FILTER (WHERE s.deal_stage IN ('Won','Lost')), 0), 2) AS win_rate,
       SUM(s.close_value) FILTER (WHERE s.deal_stage = 'Won') AS total_revenue,
       ROUND(AVG(s.close_value) FILTER (WHERE s.deal_stage = 'Won'), 2) AS avg_deal_size,
       ROUND((SUM(s.close_value) FILTER (WHERE s.deal_stage = 'Won')
              - SUM(p.sales_price) FILTER (WHERE s.deal_stage = 'Won')) * 100.0
             / NULLIF(SUM(p.sales_price) FILTER (WHERE s.deal_stage = 'Won'), 0), 2) AS spread_rate,
       ROUND(100.0 * COUNT(*) FILTER (WHERE s.deal_stage = 'Lost' AND s.sales_cycle_days <= 14)
             / NULLIF(COUNT(*) FILTER (WHERE s.deal_stage = 'Lost'), 0), 1) AS pct_lost_within_14_days,
       SUM(p.sales_price) FILTER (WHERE s.deal_stage IN ('Prospecting','Engaging')) AS open_pipeline_value
FROM sales_teams st
LEFT JOIN sales_pipeline_clean s ON s.sales_agent = st.sales_agent
LEFT JOIN products p ON s.product = p.product
GROUP BY st.manager
ORDER BY total_revenue DESC NULLS LAST;
-- Win rates are close (62.08% to 64.43%). Revenue ranges from about 1.09 million to 2.25 million.

-- 1b. Revenue per ACTIVE agent by manager (a fair comparison: every team has 5 active agents)
SELECT st.manager,
       COUNT(DISTINCT st.sales_agent) AS agents,
       COUNT(DISTINCT s.sales_agent)  AS active_agents,
       SUM(s.close_value) FILTER (WHERE s.deal_stage = 'Won') AS revenue,
       ROUND(SUM(s.close_value) FILTER (WHERE s.deal_stage = 'Won')
             / NULLIF(COUNT(DISTINCT s.sales_agent), 0), 0) AS revenue_per_active_agent
FROM sales_teams st
LEFT JOIN sales_pipeline_clean s ON s.sales_agent = st.sales_agent
GROUP BY st.manager
ORDER BY revenue_per_active_agent DESC;
-- expected: Melvin Marxen 450,386 ... Dustin Brinkmann 218,873 (about double)

-- 2. BY REGIONAL OFFICE (3 rows)
SELECT st.regional_office,
       COUNT(s.opportunity_id) AS total_deals,
       COUNT(*) FILTER (WHERE s.deal_stage IN ('Won','Lost')) AS closed_deals,
       COUNT(*) FILTER (WHERE s.deal_stage = 'Won')  AS won_deals,
       COUNT(*) FILTER (WHERE s.deal_stage = 'Lost') AS lost_deals,
       ROUND(COUNT(*) FILTER (WHERE s.deal_stage = 'Won') * 100.0
             / NULLIF(COUNT(*) FILTER (WHERE s.deal_stage IN ('Won','Lost')), 0), 2) AS win_rate,
       SUM(s.close_value) FILTER (WHERE s.deal_stage = 'Won') AS total_revenue,
       ROUND(AVG(s.close_value) FILTER (WHERE s.deal_stage = 'Won'), 2) AS avg_deal_size,
       ROUND((SUM(s.close_value) FILTER (WHERE s.deal_stage = 'Won')
              - SUM(p.sales_price) FILTER (WHERE s.deal_stage = 'Won')) * 100.0
             / NULLIF(SUM(p.sales_price) FILTER (WHERE s.deal_stage = 'Won'), 0), 2) AS spread_rate,
       ROUND(100.0 * COUNT(*) FILTER (WHERE s.deal_stage = 'Lost' AND s.sales_cycle_days <= 14)
             / NULLIF(COUNT(*) FILTER (WHERE s.deal_stage = 'Lost'), 0), 1) AS pct_lost_within_14_days,
       SUM(p.sales_price) FILTER (WHERE s.deal_stage IN ('Prospecting','Engaging')) AS open_pipeline_value
FROM sales_teams st
LEFT JOIN sales_pipeline_clean s ON s.sales_agent = st.sales_agent
LEFT JOIN products p ON s.product = p.product
GROUP BY st.regional_office
ORDER BY total_revenue DESC NULLS LAST;
-- West has the most revenue (3,568,647). Win rates are close (62.56% to 63.94%).

-- 3. BY PRODUCT (7 rows)
SELECT p.product,
       p.sales_price AS list_price,
       COUNT(s.opportunity_id) AS total_deals,
       COUNT(*) FILTER (WHERE s.deal_stage IN ('Won','Lost')) AS closed_deals,
       COUNT(*) FILTER (WHERE s.deal_stage = 'Won')  AS won_deals,
       COUNT(*) FILTER (WHERE s.deal_stage = 'Lost') AS lost_deals,
       ROUND(COUNT(*) FILTER (WHERE s.deal_stage = 'Won') * 100.0
             / NULLIF(COUNT(*) FILTER (WHERE s.deal_stage IN ('Won','Lost')), 0), 2) AS win_rate,
       SUM(s.close_value) FILTER (WHERE s.deal_stage = 'Won') AS total_revenue,
       ROUND(AVG(s.close_value) FILTER (WHERE s.deal_stage = 'Won'), 2) AS avg_deal_size,
       ROUND((SUM(s.close_value) FILTER (WHERE s.deal_stage = 'Won')
              - SUM(p.sales_price) FILTER (WHERE s.deal_stage = 'Won')) * 100.0
             / NULLIF(SUM(p.sales_price) FILTER (WHERE s.deal_stage = 'Won'), 0), 2) AS spread_rate,
       ROUND(100.0 * COUNT(*) FILTER (WHERE s.deal_stage = 'Lost' AND s.sales_cycle_days <= 14)
             / NULLIF(COUNT(*) FILTER (WHERE s.deal_stage = 'Lost'), 0), 1) AS pct_lost_within_14_days,
       SUM(p.sales_price) FILTER (WHERE s.deal_stage IN ('Prospecting','Engaging')) AS open_pipeline_value
FROM products p
LEFT JOIN sales_pipeline_clean s ON s.product = p.product
GROUP BY p.product, p.sales_price
ORDER BY total_revenue DESC NULLS LAST;
-- GTX Pro, GTX Plus Pro and MG Advanced bring 83.5% of revenue.
-- GTX Basic and MG Special take 40.3% of won deals but only 5.4% of revenue.
-- GTK 500 has only 40 deals (each worth about 26,700): treat its rates with care.

-- 4. BY SECTOR (10 sectors + Unknown)
--    The 1,425 'Unknown' deals have no account and no match in accounts. All are open deals,
--    so they have 0 closed deals and no win rate.
SELECT COALESCE(a.sector, 'Unknown') AS sector,
       COUNT(s.opportunity_id) AS total_deals,
       COUNT(*) FILTER (WHERE s.deal_stage IN ('Won','Lost')) AS closed_deals,
       COUNT(*) FILTER (WHERE s.deal_stage = 'Won')  AS won_deals,
       COUNT(*) FILTER (WHERE s.deal_stage = 'Lost') AS lost_deals,
       ROUND(COUNT(*) FILTER (WHERE s.deal_stage = 'Won') * 100.0
             / NULLIF(COUNT(*) FILTER (WHERE s.deal_stage IN ('Won','Lost')), 0), 2) AS win_rate,
       SUM(s.close_value) FILTER (WHERE s.deal_stage = 'Won') AS total_revenue,
       ROUND(AVG(s.close_value) FILTER (WHERE s.deal_stage = 'Won'), 2) AS avg_deal_size,
       ROUND((SUM(s.close_value) FILTER (WHERE s.deal_stage = 'Won')
              - SUM(p.sales_price) FILTER (WHERE s.deal_stage = 'Won')) * 100.0
             / NULLIF(SUM(p.sales_price) FILTER (WHERE s.deal_stage = 'Won'), 0), 2) AS spread_rate,
       ROUND(100.0 * COUNT(*) FILTER (WHERE s.deal_stage = 'Lost' AND s.sales_cycle_days <= 14)
             / NULLIF(COUNT(*) FILTER (WHERE s.deal_stage = 'Lost'), 0), 1) AS pct_lost_within_14_days,
       SUM(p.sales_price) FILTER (WHERE s.deal_stage IN ('Prospecting','Engaging')) AS open_pipeline_value
FROM sales_pipeline_clean s
LEFT JOIN accounts a ON s.account = a.account
LEFT JOIN products p ON s.product = p.product
GROUP BY COALESCE(a.sector, 'Unknown')
ORDER BY total_revenue DESC NULLS LAST;
-- Sector win rates run from 61.17% (finance) to 64.85% (marketing).
-- The Unknown group holds 3,330,767 of the 4,966,215 open pipeline (67%).

-- 5. REVENUE SHARE OF EACH PRODUCT WITHIN A SECTOR (each sector adds up to 100%)
SELECT COALESCE(a.sector, 'Unknown') AS sector,
       s.product,
       COUNT(*) AS won_deals,
       SUM(s.close_value) AS revenue,
       ROUND(100.0 * SUM(s.close_value)
             / SUM(SUM(s.close_value)) OVER (PARTITION BY COALESCE(a.sector, 'Unknown')), 1) AS pct_of_sector_revenue
FROM sales_pipeline_clean s
LEFT JOIN accounts a ON s.account = a.account
WHERE s.deal_stage = 'Won'
GROUP BY COALESCE(a.sector, 'Unknown'), s.product
ORDER BY sector, revenue DESC;
-- expected: employment x GTX Pro = 32.9%. GTX Pro is the top product in all 10 sectors.
-- Small groups (for example GTK 500 in a sector) rest on only a few deals.
