-- Test the connection.
select
	*
from
	mlb_qualified_batters_2006_2015_bases_occupied;

-- What's the correlation between wOBA with RISP in one season
-- and the wOBA with RISP in the next season?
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

-- The correlation is positive, but it's a weak correlation.
-- This suggests that wOBA with RISP from one season to the next
-- is quite variable. What you hit with RISP one season
-- does not really help explain or predict what you'll
-- hit in the next season. In other words, it's not sticky.

-- What about with the bases empty?
with cte as (
	select
		"Season",
		lead("Season") over (partition by "Player-additional" order by "Season") as next_season,
		"wOBA" as current_woba,
		lead("wOBA") over (partition by "Player-additional" order by "Season") as next_woba
	from
		mlb_qualified_batters_2006_2015_bases_occupied
	where
		"Split" = '---'
)
select
	regr_r2(current_woba, next_woba) as r_squared,
	corr(current_woba, next_woba) as correlation
from
	cte
where
	next_woba is not null
	and next_season = "Season" + 1;

-- The correlation is moderately weak and positive.
-- We see less year-to-year variability in wOBA
-- with the bases empty than we do with RISP.

-- What about wOBA on the season?
with cte as (
	select
		season as current_season,
		lead(season) over (partition by "Player-additional" order by season) as next_season,
		"wOBA" as current_woba,
		lead("wOBA") over (partition by "Player-additional" order by season) as next_woba
	from
		mlb_qualified_batters_2006_2015
)
select
	regr_r2(current_woba, next_woba) as r_squared,
	corr(current_woba, next_woba) as correlation
from
	cte
where
	next_woba is not null
	and next_season = current_season + 1;

-- As one might expect, the correlation is positive
-- and stronger compared to bases clear and with RISP.
-- I would assume this is largely due to the increased sample size.

-- Is there a correlation between your wOBA on the year
-- and your wOBA with RISP?
with cte as (
	select
		b."wOBA" as season_woba,
		s."wOBA" as risp_woba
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
	regr_r2(season_woba, risp_woba) as r_squared,
	corr(season_woba, risp_woba) as correlation
from
	cte;

-- It would appear that if you hit well for the year,
-- then you likely also hit well with RISP.
-- While RISP performance is not very stable from year to year, 
-- it is strongly related to a player’s overall hitting ability within the same season.

-- What about with the bases empty?
with cte as (
	select
		b."wOBA" as season_woba,
		s."wOBA" as risp_woba
	from
		mlb_qualified_batters_2006_2015 b
	join
		mlb_qualified_batters_2006_2015_bases_occupied s
	on
		b."Player-additional" = s."Player-additional"
		and b.season = s."Season"
	where
		s."Split" = '---'
)
select
	regr_r2(season_woba, risp_woba) as r_squared,
	corr(season_woba, risp_woba) as correlation
from
	cte;

-- Again, even stronger.
-- As expected because bases empty is roughly
-- half of your PA in a season.


-- Reserved for testing.
select
	"Player",
	"Season",
	"Split",
	"wOBA" as current_woba,
	lead("wOBA") over (partition by "Player-additional" order by "Season") as next_woba
from
	mlb_qualified_batters_2006_2015_bases_occupied
where
	"Split" = 'RISP'
order by
	"Player-additional",
	"Season";