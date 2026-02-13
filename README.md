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

Exploratory data analysis was conducted in the script **`robinson_eda.sql`**, which focuses on comparing season-level production to performance in specific contexts, particularly with RISP. Below are a top 5 of selected highlights from that analysis.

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

**Takeaway:** Batters like Bryce Harper, Miguel Cabrera, Albert Pujols, and Mike Trout appeared frequently. This gives evidence that batters who hit well with RISP tend to also just be good hitters.

### 2. Which batters saw the biggest decrease in wOBA with RISP in consecutive seasons?

```sql
with dropoffs as (
	select
		"Player",
		"Split",
		"Season",
		"wOBA",
		lead("Season") over (partition by "Player-additional" order by "Season") as next_season,
		lead("wOBA") over (partition by "Player-additional" order by "Season") as woba_next_season,
		lead("wOBA") over (partition by "Player-additional" order by "Season") - "wOBA" as woba_diff
from
	mlb_qualified_batters_2006_2015_bases_occupied
where
	"Split" = 'RISP'
)
select
	*
from
	dropoffs
where
	next_season = "Season" + 1
order by
	woba_diff
limit
	10;
```

**Takeaway:** The largest increase in wOBA from one season to the following season was 2012 to 2013 Freddie Freeman, who saw a .198 jump in his wOBA with RISP. 2009 to 2010 Robinson Canó saw the 10th largest jump, .131.

### 3. Who saw the largest differential between wOBA with the bases empty and wOBA with RISP?

```sql
with bases_empty as (
	select
		"Player-additional",
		"Player",
		"Season",
		"Split",
		"wOBA"
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" = '---'
),
risp as (
	select
		"Player-additional",
		"Player",
		"Season",
		"Split",
		"wOBA"
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" = 'RISP'	
)
select
	b."Player",
	b."Season",
	b."wOBA" as woba_empty,
	r."wOBA" as woba_risp,
	b."wOBA" - r."wOBA" as woba_diff
from
	bases_empty b
join
	risp r
on
	b."Player-additional" = r."Player-additional"
	and b."Season" = r."Season"
order by
	woba_diff desc
limit
	10;
```

**Takeaways:** 2009 Robinson Canó's .192 differential between wOBA with the bases clear and RISP was the largest in the sample.

### 4. What percentage of a qualified batter's PA will come with RISP, typically?

```sql
with pa as (
	select
		round(100.0 * "PA" / "PAtot",1) as pct_pa_risp
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" = 'RISP'
)
select
	round(avg(pct_pa_risp), 1) as avg_pct_pa_risp,
	min(pct_pa_risp) as min_pct_pa_risp,
	percentile_disc(0.25) within group (order by pct_pa_risp) as q1_pct_pa_risp,
	percentile_disc(0.5) within group (order by pct_pa_risp) as med_pct_pa_risp,
	percentile_disc(0.75) within group (order by pct_pa_risp) as q3_pct_pa_risp,
	max(pct_pa_risp) as max_pct_pa_risp
from
	pa;
```

**Takeaways:** On average, a batter will typically see 26.3% of his PA come with RISP. The five number summary is 16.1%, 23.8%, 26.3%, 28.8%, and 36.6%. About 50% of batters saw between 23.8% and 28.8% of their PA come with RISP. The median being equal to the mean suggests that the distribution is roughly symmetric.

### 5. What's the average difference in wOBA for the season and wOBA with RISP?

```sql
with batters as (
	select
		b."Player-additional" as player_id,
		b.player,
		b.season,
		b."wOBA" - s."wOBA" as diff_woba
	from 
		mlb_qualified_batters_2006_2015 b
	join 
		mlb_qualified_batters_2006_2015_bases_occupied s
	on 
		b."Player-additional" = s."Player-additional"
		and b.season = s."Season"
	where 
		s."Split" = 'RISP'
),
player_avgs as (
	select
		player_id,
		avg(diff_woba) as player_avg_diff,
		avg(abs(diff_woba)) as player_abs_avg_diff
	from 
		batters
	group by 
		player_id
	having 
		count(*) >= 5
)
select
	round(avg(player_avg_diff), 3) as avg_diff_woba,
	round(avg(player_abs_avg_diff), 3) as abs_avg_diff_woba
from 
	player_avgs;
```

**Takeaways:** The average difference (signed) is .001. The absolute average difference (unsigned) is .028. Players will see fluctuations of 28 points of wOBA is either direction, but systematically the sample hit basically the same across the entire sample.

Correlation analysis was conducted in the script **`robinson_regression.sql`**, which focuses on comparing season-to-season correlation between wOBA across splits. Below are a top 3 of selected highlights from that analysis.

### 1. What is the correlation between wOBA with RISP in one season and wOBA with RISP in the next season?

```sql
with cte as (
	select
		"Season",
			lead("Season") over (partition by "Player-additional" order by "Season") as next_season,
		"wOBA" as current_woba,
		lead("wOBA") over (partition by "Player-additional" order by "Season") as next_woba
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" = 'RISP'
)
select
	regr_r2(current_woba, next_woba) as r_squared,
	corr(current_woba, next_woba) as correlation
from
	cte
where
	next_woba is not null
	and next_season = "Season" + 1;
```

**Takeaway:** R-squared is .090, meaning about 9% of the variance in next season's wOBA with RISP is accounted by current season's wOBA with RISP. The correlation is .299, which suggests a weak relationship. In other words, this "skill" is not particularly sticky.

### 2. Is there a correlation between wOBA for the season, and wOBA with RISP?

```sql
with cte as (
	select
		b."wOBA" as season_woba,
		s."wOBA" as risp_woba
	from
		mlb_qualified_batted_2006_2015 b
	join
		mlb_qualified_batted_2006_2015_bases_occupied s
	on
		b."Player-additional" = s."Player-additional"
		and b.season = s."Season"
	where
		s."Split" = 'RISP'
)
select
	regr_r2(season_woba, risp_woba) as r_squared,
	corr(season_woba, risp_woba) as correlation
from
	cte;
```

**Takeaways:** R-squared is 0.466, so about 47% of the variance in wOBA with RISP is explained by wOBA for the year. Also, correlation is 0.683, which suggests a strong correlation between these two variables. Generally, if you hit well for the year, it means you also hit well with RISP.

### 3. Is there a correlation between wOBA for the season, and wOBA with the bases empty?

```sql
with cte as (
	select
		b."wOBA" as season_woba,
		s."wOBA" as empty_woba
	from
		mlb_qualified_batted_2006_2015 b
	join
		mlb_qualified_batted_2006_2015_bases_occupied s
	on
		b."Player-additional" = s."Player-additional"
		and b.season = s."Season"
	where
		s."Split" = '---'
)
select
	regr_r2(season_woba, empty_woba) as r_squared,
	corr(season_woba, empty_woba) as correlation
from
	cte;
```

**Takeaways:** R-squared is 0.772 and correlation is 0.879, both improvements over that with RISP. Bases empty occurs far more often in a player's season, so the increase in correlation is likely related to the increase in sample size.

---

## Tableau and Figures

Tableau is the tool I use for data visualizations. I recommend visiting my Tableau Public account, where you will find the dashboard for this article. There, you can explore the data yourself.

[Here's To You, Mr. Robinson Dashboard](https://public.tableau.com/views/HeresToYouMr_Robinson/BarCharts?:language=en-US&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link)

Additionally, check out the figures folder, which contains the various visualizations used in this article. All of these were created in Tableau.

---

## Conclusion

While wOBA is context-neutral and may overlook some nuances related to bases occupied splits, this is not a bug. Although wOBA averages out the run value of all offensive events, it still effectively captures a player's actual run production through metrics like RE24. The disparities between a player's seasonal wOBA and their wOBA with RISP are likely due to small sample variation rather than a fundamental issue with the metric itself.
