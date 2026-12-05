# CRM Sales Performance Analysis

Where we win, where we lose, and what to change: an analysis of 8,800 B2B sales opportunities, with a report, a slide deck and an interactive Power BI dashboard.

**Dashboard preview**

![Dashboard page 1](images/dashboard_page1.png)
![Dashboard page 2](images/dashboard_page2.png)

## Business problem

A sales head at a B2B computer hardware company needs to know who is strong or weak, where the money comes from, whether lost deals follow a pattern, and what the open pipeline is worth.

## Key results

| Metric | Result |
|---|---|
| Deals | 8,800 (Won 4,238, Lost 2,473, Engaging 1,589, Prospecting 500) |
| Win rate | 63.15% (4,238 of 6,711 closed deals) |
| Revenue | 10,005,534, average deal 2,360.91 |
| Sales cycle | Won: 51.8 days average (median 57). Lost: 41.5 days average (median 14) |
| Open pipeline | 4,966,215 at list price: about 2.46 million expected from Engaging deals, plus about 0.68 million upside from Prospecting |

## Main findings

1. About half of the lost deals (50.5%) close within 14 days, in every sector, manager, region and product.
2. Win rates are close across sectors, regions and managers. The real gaps are in revenue: revenue per active agent differs by about double between managers.
3. Three products bring 83.5% of revenue. The two cheapest take 40.3% of won deals but only 5.4% of revenue.
4. Agent win rates range from 54.98% to 69.95%. Price spread and deal length do not explain the gap.
5. Two-thirds of the open pipeline has no account recorded.

## Recommendations

- Record a loss reason for every lost deal, and review the deals lost within 14 days.
- Make the account a required field before a deal reaches Engaging.
- Plan with about 2.5 million from the open pipeline, and treat Prospecting as upside.
- Focus selling effort on GTX Pro, GTX Plus Pro and MG Advanced.
- Evaluate agents and managers on several measures together, not on win rate alone.

## Tools and method

- **PostgreSQL:** loaded the five tables, profiled and cleaned the data, and built summary tables by agent, manager, region, product and sector.
- **Power BI:** star-schema model, date table, DAX measures, a field parameter that switches every chart between region, product, agent, sector and manager, and conditional formatting.
- **Data cleaning:** fixed a product name mismatch that would have silently dropped 1,480 deals (17%) from joins, corrected a misspelled sector, and kept 1,425 deals with no account as "Unknown" (all are open deals).

## Data

[Maven Analytics](https://www.mavenanalytics.io/data-playground) CRM Sales Opportunities dataset (public domain, fictional): sales pipeline (8,800 deals), accounts (85), products (7) and sales teams (35 agents, 6 managers, 3 regional offices). Deals run from October 2016 to December 2017.

## Limits

- The data is fictional, so the findings show the method, not real business facts.
- It is a snapshot with no loss reasons, so it shows what happens, not why.
- Differences of a few points in win rate are within normal chance.
- Expected revenue is an estimate that uses list prices and the overall win rate.

## How I built this

I used Claude (an AI assistant) for guidance and rectification (without losing privacy of the data): to ask suggestion, rectify DAX and SQL Query. I ran every query, built the dashboard, and prepared the reports and recommendations on my own.


## Author

Mohammed Aslam, data analyst in training.
