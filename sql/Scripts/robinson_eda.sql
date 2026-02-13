-- Test the connection.
select
	*
from
	mlb_qualified_batters_2006_2015 mqb;

select
	*
from
	mlb_qualified_batters_2006_2015_bases_occupied mqbbo;

-- Who were the batters who performed the best when the bases were empty?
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
	s."Split" = '---'
order by
	s."sOPS+" desc;

-- Who were the batters who performed the best w/ RISP?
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

-- These appear to just be good batters.
-- They performed well in the split and on the season.

-- Who were the batters with a sub-100 OPS+
-- and 100+ sOPS+ w/ RISP?
select
	b.player,
	b.season,
	s."Split" as split,
	b."wOBA" as season_woba,
	s."wOBA" as split_woba,
	b."wOBA" - s."wOBA" as woba_diff,
	b."OPS+",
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
	and b."OPS+" < 100
	and s."sOPS+" > 100
order by
	s."sOPS+" desc;

-- These would be guys who well outperformed their overall season OPS.

-- So, who were on the other end?
-- Who had an OPS+ > 100 and sOPS+ < 100?
select
	b.player,
	b.season,
	s."Split" as split,
	b."wOBA" as season_woba,
	s."wOBA" as split_woba,
	b."wOBA" - s."wOBA" as woba_diff,
	b."OPS+", 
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
	and b."OPS+" > 100
	and s."sOPS+" < 100
order by
	s."sOPS+";

-- These would be guys who wilted with RISP.
-- Again, we aren't really seeing THAT great of hitters
-- in this sample. 2009 Robinson Cano and 2013 Will Venable
-- are the standouts. They were decently above average on
-- the season, but really underperformed when a runner was
-- in scoring position

-- Does a batter's wOBA w/ RISP tend to differ a lot from year to year?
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
	"Player",
	"Season";

-- It sure looks like it can vary from being consistent to being up and down, depending on the player.
-- But, the differences seem to be rather small.

-- How much did the difference tend to be in the Triple Slash Line and wOBA?
with risp_batters as (
	select 
		lead("AVG") over (partition by "Player-additional" order by "Season") - "AVG" as avg_diff,
		lead("OBP") over (partition by "Player-additional" order by "Season") - "OBP" as obp_diff,
		lead("SLG") over (partition by "Player-additional" order by "Season") - "SLG" as slg_diff,
		lead("wOBA") over (partition by "Player-additional" order by "Season") - "wOBA" as woba_diff
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" = 'RISP'
)
select
	AVG(risp_batters.avg_diff) as avg,
	AVG(risp_batters.obp_diff) as obp,
	AVG(risp_batters.slg_diff) as slg,
	AVG(risp_batters.woba_diff) as woba
from risp_batters;

-- Year-to-year changes in RISP performance are small on average.
-- The mean differences are only ~3 points of AVG, ~4 points of OBP,
-- ~9 points of SLG, and ~5 points of wOBA.
-- This suggests that, across the league, hitting with RISP
-- does not systematically improve or decline from season to season.

-- What if I don't take the signed difference?
with risp_batters as (
	select 
		abs(lead("AVG") over (partition by "Player-additional" order by "Season") - "AVG") as avg_diff,
		abs(lead("OBP") over (partition by "Player-additional" order by "Season") - "OBP") as obp_diff,
		abs(lead("SLG") over (partition by "Player-additional" order by "Season") - "SLG") as slg_diff,
		abs(lead("wOBA") over (partition by "Player-additional" order by "Season") - "wOBA") as woba_diff
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" = 'RISP'
)
select
	AVG(risp_batters.avg_diff) as avg,
	AVG(risp_batters.obp_diff) as obp,
	AVG(risp_batters.slg_diff) as slg,
	AVG(risp_batters.woba_diff) as woba
from risp_batters;

-- From year to year, a player's stats with RISP
-- tend to differ by ~45 points of AVG, ~47 points of OBP,
-- ~88 points of SLG, and ~48 points of OPS.
-- While the league as a whole does not systematically
-- improve or decline from season to season, individual
-- players can experience substantial shifts in their
-- performance with RISP.

-- Who saw the biggest drop off in consecutive seasons?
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

-- Who saw the biggest improvement in consecutive seasons?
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
	woba_diff desc
limit
	10;

-- This article will be about Robinson Cano.
-- How did his wOBA with RISP vary year to year?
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
	and "Player-additional" = 'canoro01'
order by
	"Season";

-- He dropped off massively in 2009, but then rebounded in 2010.
-- What does that average out to?
with robbie as (
	select 
		"Player",
		"Season",
		"Split",
		"wOBA",
		lead("wOBA") over (partition by "Player-additional" order by "Season") as woba_next_season,
		lead("wOBA") over (partition by "Player-additional" order by "Season") - "wOBA" as woba_diff,
		abs(lead("wOBA") over (partition by "Player-additional" order by "Season") - "wOBA") as abs_woba_diff
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" = 'RISP'
		and "Player-additional" = 'canoro01'
)
select
	avg(woba_diff) as avg_change,
	avg(abs_woba_diff ) as avg_abs_change
from robbie;

-- His average change in OPS year-to-year
-- is pretty consistent with the sample.
-- He was maybe a tad more volatile with RISP
-- as his average absolute change was about 56
-- points of wOBA, but that's still consistent
-- with the average of the sample.

-- How did Robinson Cano's season wOBA compare to his wOBA w/ RISP?
select
	b.player,
	r."Split",
	b.season,
	b."wOBA" as woba_season,
	r."wOBA" as woba_risp,
	b."wOBA" - r."wOBA" as woba_diff
from
	mlb_qualified_batters_2006_2015 b
join
	mlb_qualified_batters_2006_2015_bases_occupied r
	on b."Player-additional" = r."Player-additional"
	and b.season = r."Season"
where
	b."Player-additional" = 'canoro01'
	and r."Split" = 'RISP'
order by
	b.season;

-- 2009 really seems like a blip.
-- What was his average difference?
with robbie as (
	select
		b.player,
		r."Split",
		b.season,
		b."wOBA" as woba_season,
		r."wOBA" as woba_risp,
		b."wOBA" - r."wOBA" as woba_diff
	from
		mlb_qualified_batters_2006_2015 b
	join
		mlb_qualified_batters_2006_2015_bases_occupied r
		on b."Player-additional" = r."Player-additional"
		and b.season = r."Season"
	where
		b."Player-additional" = 'canoro01'
		and r."Split" = 'RISP'
	order by
		b.season
)
select
	avg(woba_diff) as avg_diff,
	avg(abs(woba_diff)) as avg_abs_diff
from
	robbie;

-- Over this sample, there really wasn't much
-- of a difference between his season wOBA
-- and RISP wOBA. Though, he did tend to have
-- better numbers on the season. His average
-- absolute difference was about 43 points of wOBA.
-- His average difference was about 18 points of wOBA,
-- suggesting that he tended to hit worse with RISP, but
-- not dramatically so.

-- How did the entire sample do?
with league as (
	select
		b.player,
		r."Split",
		b.season,
		b."wOBA" as woba_season,
		r."wOBA" as woba_risp,
		b."wOBA" - r."wOBA" as woba_diff
	from
		mlb_qualified_batters_2006_2015 b
	join
		mlb_qualified_batters_2006_2015_bases_occupied r
		on b."Player-additional" = r."Player-additional"
		and b.season = r."Season"
	where
		r."Split" = 'RISP'
	order by
		b.season
)
select
	avg(woba_diff) as avg_diff,
	avg(abs(woba_diff)) as avg_abs_diff
from
	league;

-- This sample basically hit the same 
-- for the season as they did with RISP,
-- as the average difference was less than
-- one point of wOBA. The average absolute
-- difference of 29 points is still relatively small.

-- How do his splits with the bases empty
-- and with RISP comapre?
select
	"Player",
	"Season",
	max(case when "Split" = '---'  then "AVG" end) as avg_bases_empty,
	max(case when "Split" = 'RISP' then "AVG" end) as avg_risp,
	max(case when "Split" = '---'  then "AVG" end)
	- max(case when "Split" = 'RISP' then "AVG" end) as avg_diff,
	max(case when "Split" = '---'  then "OBP" end) as obp_bases_empty,
	max(case when "Split" = 'RISP' then "OBP" end) as obp_risp,
	max(case when "Split" = '---'  then "OBP" end)
	- max(case when "Split" = 'RISP' then "OBP" end) as obp_diff,
	max(case when "Split" = '---'  then "SLG" end) as slg_bases_empty,
	max(case when "Split" = 'RISP' then "SLG" end) as slg_risp,
	max(case when "Split" = '---'  then "SLG" end)
	- max(case when "Split" = 'RISP' then "SLG" end) as slg_diff,
	max(case when "Split" = '---'  then "wOBA" end) as woba_bases_empty,
	max(case when "Split" = 'RISP' then "wOBA" end) as woba_risp,
	max(case when "Split" = '---'  then "wOBA" end)
	- max(case when "Split" = 'RISP' then "wOBA" end) as woba_diff
from
	mlb_qualified_batters_2006_2015_bases_occupied
where
	"Player-additional" = 'canoro01'
	and "Split" in ('---', 'RISP')
group by
	"Player",
	"Season"
order by
	"Season";

-- Again, we see some variation, but it's up and down.
-- It also seems like it's often within the variation
-- we might expect.

-- What was his average variation?
with robbie as (
	select
		"Player",
		"Season",
		max(case when "Split" = '---'  then "AVG" end) as avg_bases_empty,
		max(case when "Split" = 'RISP' then "AVG" end) as avg_risp,
		max(case when "Split" = '---'  then "AVG" end)
		- max(case when "Split" = 'RISP' then "AVG" end) as avg_diff,
		abs(max(case when "Split" = '---'  then "AVG" end)
		- max(case when "Split" = 'RISP' then "AVG" end)) as avg_abs_diff, 
		max(case when "Split" = '---'  then "OBP" end) as obp_bases_empty,
		max(case when "Split" = 'RISP' then "OBP" end) as obp_risp,
		max(case when "Split" = '---'  then "OBP" end)
		- max(case when "Split" = 'RISP' then "OBP" end) as obp_diff,
		abs(max(case when "Split" = '---'  then "OBP" end)
		- max(case when "Split" = 'RISP' then "OBP" end)) as obp_abs_diff,
		abs(max(case when "Split" = '---'  then "SLG" end)
		- max(case when "Split" = 'RISP' then "SLG" end)) as slg_abs_diff,
		max(case when "Split" = '---'  then "SLG" end) as slg_bases_empty,
		max(case when "Split" = 'RISP' then "SLG" end) as slg_risp,
		max(case when "Split" = '---'  then "SLG" end)
		- max(case when "Split" = 'RISP' then "SLG" end) as slg_diff,
		max(case when "Split" = '---'  then "wOBA" end) as woba_bases_empty,
		max(case when "Split" = 'RISP' then "wOBA" end) as woba_risp,
		max(case when "Split" = '---'  then "wOBA" end)
		- max(case when "Split" = 'RISP' then "wOBA" end) as woba_diff,
		abs(max(case when "Split" = '---'  then "wOBA" end)
		- max(case when "Split" = 'RISP' then "wOBA" end)) as woba_abs_diff
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Player-additional" = 'canoro01'
		and "Split" in ('---', 'RISP')
	group by
		"Player",
		"Season"
	order by
		"Season"
)
select
	avg(avg_diff) as avg_avg_diff,
	avg(avg_abs_diff) as abs_avg_avg_diff,
	avg(obp_diff) as avg_obp_diff,
	avg(obp_abs_diff) as abs_avg_obp_diff,
	avg(slg_diff) as avg_slg_diff,
	avg(slg_abs_diff) as abs_avg_slg_diff,
	avg(woba_diff) as avg_woba_diff,
	avg(woba_abs_diff) as abs_avg_woba_diff
from
	robbie;

-- What is the average difference across the League?
with league as (
	select
		"Player",
		"Season",
		max(case when "Split" = '---'  then "AVG" end) as avg_bases_empty,
		max(case when "Split" = 'RISP' then "AVG" end) as avg_risp,
		max(case when "Split" = '---'  then "AVG" end)
		- max(case when "Split" = 'RISP' then "AVG" end) as avg_diff,
		abs(max(case when "Split" = '---'  then "AVG" end)
		- max(case when "Split" = 'RISP' then "AVG" end)) as avg_abs_diff, 
		max(case when "Split" = '---'  then "OBP" end) as obp_bases_empty,
		max(case when "Split" = 'RISP' then "OBP" end) as obp_risp,
		max(case when "Split" = '---'  then "OBP" end)
		- max(case when "Split" = 'RISP' then "OBP" end) as obp_diff,
		abs(max(case when "Split" = '---'  then "OBP" end)
		- max(case when "Split" = 'RISP' then "OBP" end)) as obp_abs_diff,
		abs(max(case when "Split" = '---'  then "SLG" end)
		- max(case when "Split" = 'RISP' then "SLG" end)) as slg_abs_diff,
		max(case when "Split" = '---'  then "SLG" end) as slg_bases_empty,
		max(case when "Split" = 'RISP' then "SLG" end) as slg_risp,
		max(case when "Split" = '---'  then "SLG" end)
		- max(case when "Split" = 'RISP' then "SLG" end) as slg_diff,
		max(case when "Split" = '---'  then "wOBA" end) as woba_bases_empty,
		max(case when "Split" = 'RISP' then "wOBA" end) as woba_risp,
		max(case when "Split" = '---'  then "wOBA" end)
		- max(case when "Split" = 'RISP' then "wOBA" end) as woba_diff,
		abs(max(case when "Split" = '---'  then "wOBA" end)
		- max(case when "Split" = 'RISP' then "wOBA" end)) as woba_abs_diff
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" in ('---', 'RISP')
	group by
		"Player",
		"Season"
	order by
		"Season"
)
select
	avg(avg_diff) as avg_avg_diff,
	avg(avg_abs_diff) as abs_avg_avg_diff,
	avg(obp_diff) as avg_obp_diff,
	avg(obp_abs_diff) as abs_avg_obp_diff,
	avg(slg_diff) as avg_slg_diff,
	avg(slg_abs_diff) as abs_avg_slg_diff,
	avg(woba_diff) as avg_woba_diff,
	avg(woba_abs_diff) as abs_avg_woba_diff
from
	league;

-- Generally, it looks like the League as a whole tends to
-- hit better with RISP, but the differences are so small.
-- It's a 3 point difference in wOBA.
-- The unsigned average difference is only 41 points,
-- suggesting that there can be volatility on a year-to-year basis,
-- but over many, many samples the differences tend to cancel out.

-- Which players in this sample saw dramatically
-- different results with RISP compared to their
-- season? Let's start with the players who underperformed!
select
	b.player,
	b.season,
	b."wOBA" as woba_season,
	s."wOBA" as woba_risp,
	b."wOBA" - s."wOBA" as woba_diff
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
	woba_diff desc
limit
	10;

-- Who overperformed?
select
	b.player,
	b.season,
	b."wOBA" as woba_season,
	s."wOBA" as woba_risp,
	b."wOBA" - s."wOBA" as woba_diff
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
	woba_diff
limit
	10;

-- Who saw the largest differential between
-- wOBA with the bases empty and RISP?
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

-- What about the other way around?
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
	woba_diff
limit
	10;

-- If wOBA with RISP is volatile, maybe it's
-- because the percentage of total plate appearances are fairly low,
-- causing small sample variability?

-- What was the average percentage of PA w/ RISP?
select
	round(100.0 * sum("PA") / sum("PAtot"),1) as pct_pa_risp
from
	mlb_qualified_batters_2006_2015_bases_occupied
where
	"Split" = 'RISP';


-- On average, a player might only get 26% of their PA with RISP.
-- What about the median (and the five number summary)?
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
	PERCENTILE_DISC(0.25) within group (order by pct_pa_risp) as q1_pct_pa_risp,
	PERCENTILE_DISC(0.5) within group (order by pct_pa_risp) as med_pct_pa_risp,
	PERCENTILE_DISC(0.75) within group (order by pct_pa_risp) as q3_pct_pa_risp,
	max(pct_pa_risp) as max_pct_pa_risp
from
	pa;

-- It would appear the distribution is roughly symmetric.
-- Feels safe to say that the center is around 26% of the season's PA
-- will come with RISP. 50% of players in this sample
-- had between 23.8 and 28.8% of PA with RISP.
-- Over 600 PA in a season,
-- that's about 138 - 168 PA w/ RISP. That's a small sample.

-- Who got nearly 37% of their PA in a season with RISP?
with batters as (
	select
		"Player",
		"Season",
		"Split",
		round(100.0 * "PA" / "PAtot", 1) as pct_pa_risp,
		rank() over (order by 100.0 * "PA" / "PAtot" desc) as pct_pa_risp_rank
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" = 'RISP'
)
select
	*
from
	batters
where
	pct_pa_risp_rank = 1;

-- Who was last?
with batters as (
	select
		"Player",
		"Season",
		"Split",
		round(100.0 * "PA" / "PAtot", 1) as pct_pa_risp,
		rank() over (order by 100.0 * "PA" / "PAtot") as pct_pa_risp_rank
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" = 'RISP'
)
select
	*
from
	batters
where
	pct_pa_risp_rank = 1;

-- What about the five number summary for the bases empty?
with pa as (
	select
		round(100.0 * "PA" / "PAtot", 1) as pct_pa_empty
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" = '---'
)
select
	round(avg(pct_pa_empty), 1) as avg_pct_pa_empty,
	min(pct_pa_empty) as min_pct_pa_empty,
	PERCENTILE_DISC(0.25) within group (order by pct_pa_empty) as q1_pct_pa_empty,
	PERCENTILE_DISC(0.5) within group (order by pct_pa_empty) as med_pct_pa_empty,
	PERCENTILE_DISC(0.75) within group (order by pct_pa_empty) as q3_pct_pa_empty,
	max(pct_pa_empty) as max_pct_pa_empty
from
	pa;

-- 50% of players in this sample got between 52.3 and 58.7% of
-- their season's PA with the bases empty.
-- Who was first?
with batters as (
	select
		"Player",
		"Season",
		"Split",
		round(100.0 * "PA" / "PAtot", 1) as pct_pa_risp,
		rank() over (order by 100.0 * "PA" / "PAtot" desc) as pct_pa_risp_rank
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" = '---'
)
select
	*
from
	batters
where
	pct_pa_risp_rank = 1;

-- Not surprising considering the previous result.

-- Who was last?
with batters as (
	select
		"Player",
		"Season",
		"Split",
		round(100.0 * "PA" / "PAtot", 1) as pct_pa_risp,
		rank() over (order by 100.0 * "PA" / "PAtot") as pct_pa_risp_rank
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" = '---'
)
select
	*
from
	batters
where
	pct_pa_risp_rank = 1;

-- Kazuo Matsui came up as a "clutch" performer with RISP.
-- In 2009, his wOBA was dreadful, but with RISP he was amazing.
-- Was he a clutch hitter?
select
	"Player",
	"Season",
	max(case when "Split" = '---'  then "AVG" end) as avg_bases_empty,
	max(case when "Split" = 'RISP' then "AVG" end) as avg_risp,
	max(case when "Split" = '---'  then "AVG" end)
	- max(case when "Split" = 'RISP' then "AVG" end) as avg_diff,
	max(case when "Split" = '---'  then "OBP" end) as obp_bases_empty,
	max(case when "Split" = 'RISP' then "OBP" end) as obp_risp,
	max(case when "Split" = '---'  then "OBP" end)
	- max(case when "Split" = 'RISP' then "OBP" end) as obp_diff,
	max(case when "Split" = '---'  then "SLG" end) as slg_bases_empty,
	max(case when "Split" = 'RISP' then "SLG" end) as slg_risp,
	max(case when "Split" = '---'  then "SLG" end)
	- max(case when "Split" = 'RISP' then "SLG" end) as slg_diff,
	max(case when "Split" = '---'  then "wOBA" end) as woba_bases_empty,
	max(case when "Split" = 'RISP' then "wOBA" end) as woba_risp,
	max(case when "Split" = '---'  then "wOBA" end)
	- max(case when "Split" = 'RISP' then "wOBA" end) as woba_diff
from
	mlb_qualified_batters_2006_2015_bases_occupied
where
	"Player-additional" = 'matsuka01'
	and "Split" in ('---', 'RISP')
group by
	"Player",
	"Season"
order by
	"Season";

-- 2009 was his only qualified season in the sample.
-- In that season, he certainly elevated his game with RISP.
-- He saw big increases in his rate stats:
-- 93 points of AVG, 113 points of OBP,
-- 250 points of SLG, and 132 points of wOBA.

-- Was Robbie strikeout prone in these situations?
select
	"Player",
	"Season",
	"Split",
	round(100.0 * "SO" / "PA",1) as k_rate
from
	mlb_qualified_batters_2006_2015_bases_occupied
where
	"Season" = 2009
	and "Split" = 'RISP'
	and "Player-additional" = 'canoro01'
order by
	k_rate;

-- How did this rate compare with the rest of the League?
select
	round(100.0 * sum("SO") / sum("PA"),1) as k_rate
from
	mlb_qualified_batters_2006_2015_bases_occupied
where
	"Season" = 2009
	and "Split" = 'RISP';

-- He struckout less frequently than the rest of the sample with RISP.
-- What was the five number summary?
with league as (
	select
		"Player",
		"Season",
		"Split",
		round(100.0 * "SO" / "PA", 1) as k_rate
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Season" = 2009
		and "Split" = 'RISP'
)
select
	min(k_rate) as min_k_rate,
	PERCENTILE_DISC(0.25) within group (order by k_rate) as q1_k_rate,
	PERCENTILE_DISC(0.5) within group (order by k_rate) as med_k_rate,
	PERCENTILE_DISC(0.75) within group (order by k_rate) as q3_k_rate,
	max(k_rate) as max_k_rate
from
	league;

-- He was above the 75th percentile. 
-- (~75% of batters had a worse K% than Robinson Cano in 2009.)
-- What percentile, exactly?
with league as (
  select
    "Player-additional",
    "Season",
    "Split",
    round(100.0 * "SO" / "PA", 1) AS k_rate
  from 
  	mlb_qualified_batters_2006_2015_bases_occupied
  where
    "Season" = 2009
    and "Split" = 'RISP'
),
ranked as (
  select
    "Player-additional",
    k_rate,
    100 * (1 - cume_dist() over (order by k_rate)) as percentile
  from 
  	league
)
select 
	*
from 
	ranked
where 
	"Player-additional" = 'canoro01';

-- He was at the 77th percentile.

-- Who were the batters whose average difference
-- was below zero, meaning they tended to hit
-- better with RISP when compared to their
-- season wOBA?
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
)
select
    player_id,
    player,
    count(*) as seasons,
    round(avg(diff_woba), 3) as avg_diff_woba
from 
	batters
group by 
	player_id, player
having
	count(*) >= 5
order by 
	avg_diff_woba
limit
 	10;

-- Who consistently hit worse?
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
)
select
    player_id,
    player,
    count(*) as seasons,
    round(avg(diff_woba), 3) as avg_diff_woba
from 
	batters
group by 
	player_id, player
having
	count(*) >= 5
order by 
	avg_diff_woba desc
limit
	10;

-- Even still, these differences are relatively small.

-- What about the average absolute difference?
with batters as (
    select
        b."Player-additional" as player_id,
        b.player,
        b.season,
        b."wOBA" - s."wOBA" as diff_woba
    from mlb_qualified_batters_2006_2015 b
    join mlb_qualified_batters_2006_2015_bases_occupied s
       on b."Player-additional" = s."Player-additional"
       and b.season = s."Season"
    where s."Split" = 'RISP'
),
player_avgs as (
    select
        player_id,
        avg(diff_woba) as player_avg_diff,
        avg(abs(diff_woba)) as player_abs_avg_diff
    from batters
    group by player_id
    having count(*) >= 5
)
select
	round(avg(player_avg_diff), 3) as avg_diff_woba,
    round(avg(player_abs_avg_diff), 3) as abs_avg_diff_woba
from player_avgs;


-- Reserved for exploring a specific player's splits.
select
	"Player",
	"Season",
	"Split",
	"AVG",
	"OBP",
	"SLG",
	"wOBA"
from
	mlb_qualified_batters_2006_2015_bases_occupied
where
	"Player-additional" = 'matsuka01'
	and "Season" = 2009;

-- Reserved for exploring a specific player's season stats.
select
	player,
	season,
	ba,
	obp,
	slg,
	"wOBA" 
from
	mlb_qualified_batters_2006_2015
where
	"Player-additional" = 'matsuka01'
	and season = 2009;
	
select
	b."Player-additional" as player_id,
	b.player, 
	b.season,
	b."wOBA" as season_woba,
	s."wOBA" as risp_woba,
	b."wOBA" - s."wOBA" as diff_woba
from
	mlb_qualified_batters_2006_2015 b
join
	mlb_qualified_batters_2006_2015_bases_occupied s
on
	b."Player-additional" = s."Player-additional"
	and b.season =  s."Season"
where
	s."Split" = 'RISP';