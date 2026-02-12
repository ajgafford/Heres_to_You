# Here's To You, Mr. Robinson

Welcome to the companion repo for my article *Here's To You, Mr. Robinson* on my baseball analysis Substack *Reached on Error*. This project includes data analysis, visualizations, and code supporting the analysis.

---

## About the Article

The purpose of my blog is education. I use it to teach my subscribers about baseball history and sabermetric analysis, blending historical context with advanced statistics to make the content accessible yet thorough.

This particular article focuses on Robinson Canó's 2009 regular season and the disparity between his wOBA for the season and with runners in scoring position (RISP). I explore the context-dependence of RE24, the context-neutrality of weighted On-Base Average (wOBA), and the variance of a split like RISP due to its small sample size on the season.

---

## Repository Structure

- **`data/`** — Contains raw and processed CSV datasets used in analysis
- **`figures/`** — Charts used in blog posts
- **`sql/`** — SQL scripts used for data transformation, querying, and correlation analysis  
- **`tableau/`** — Tableau workbook files and dashboard exports supporting the visualization parts.

---

## SQL Writeup

The analysis features in this article relied heavily on SQL.

One of the core SQL scripts in this repository (**`robinson_woba.sql`**) is responsible for calculating wOBA directly from event-level seasonal and split data.

Rather than importing precomputed wOBA values, the metric is reconstructed using linear weight constants published by FanGraphs for the relevant run environment. Each offensive event (BB, HBP, 1B, 2B, 3B, HR) is weighted according to its average run value and scaled to resemble on-base percentage.

```sql
alter table 
	mlb_qualified_batters_2006_2015 
add column 
	"wOBA" DECIMAL(6,4);

update 
	mlb_qualified_batters_2006_2015 b
set "wOBA" =
    (
        (b.bb - b.ibb) * w."wBB" +
        b.hbp     * w."wHBP" +
        b."1B" * w."w1B"  +
        b."2B" * w."w2B"  +
        b."3B" * w."w3B"  +
        b.hr * w."wHR" 
    )
    /
    nullif(
        b.ab + b.bb - b.ibb + b.hbp + b.sf,
        0
    )
from
	mlb_woba_constants w
where 
	b.season = w."Season";
```

From a technical perspective, this script demonstrates end-to-end metric construction in SQL: transforming raw event data, joining against season-specific constants, handling edge cases safely, and producing a reusable analytical feature for downstream analysis.

Exploratory data analysis was conducted in the script **`robinson_eda.sql`**, which focuses on comparing season-level production to performance in specific contexts, particularly with RISP. Below are selected highlights from that analysis.

### 1. Who were the batters in this sample who hit the best with RISP? 

```sql
select
	b.player,
	b.season,
	s."Split" as split,
	b."wOBA" as season_woba,
	s."wOBA" as split_woba,
	b."wOBA" - s."wOBA" as woba_diff,
	s."sOPS+" 
from
	mlb_qualified_batters_2006_2015 b
join
	mlb_qualified_batters_2006_2015_bases_occupied s
on
	b."Player-additional" = s."Player-additional" 
	and b.season = s."Season"
where
	s."Split" = 'RISP'
order by
	s."sOPS+" desc;
```

**Takeaway:** Batters who hit well with RISP tend to also hit well on the season.

### 2. Which batters saw the biggest decrease in wOBA with RISP in from one season to the next?

```sql
select 
	"Player",
	"Season",
	"Split",
	"wOBA",
	lead("wOBA") over (partition by "Player-additional" order by "Season") as woba_next_season,
	lead("wOBA") over (partition by "Player-additional" order by "Season") - "wOBA" as woba_diff
from
	mlb_qualified_batters_2006_2015_bases_occupied
where
	"Split" = 'RISP'
order by
	woba_diff
limit
	10;
```

**Takeaway:** 
