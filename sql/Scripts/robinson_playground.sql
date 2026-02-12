-- Test the connection
select
	*
from 
	mlb_qualified_batters_2006_2015_bases_occupied as splits
limit
	10;

-- Who has the highest OPS with the bases empty by season?
select
	"Player",
	"Season",
	"PA",
	"PAtot",
	"OPS",
	"AVG",
	"OBP",
	"SLG",
	"sOPS+",
	"tOPS+"
from 
	mlb_qualified_batters_2006_2015_bases_occupied splits
where
	"Split" = '---'
order by
	"OPS" desc
limit
	10;

-- Who has the highest OPS with men on?
select
	"Player",
	"Season",
	"PA",
	"PAtot",
	"OPS",
	"AVG",
	"OBP",
	"SLG",
	"sOPS+",
	"tOPS+"
from 
	mlb_qualified_batters_2006_2015_bases_occupied splits
where
	"Split" = 'Men On'
order by
	"OPS" desc
limit
	10;

-- Who has the highest OPS with RISP?
select
	"Player",
	"Season",
	"PA",
	"PAtot",
	ROUND(100 * "PA" / "PAtot", 1) as pct_total
	RANK() over (partition by "Season" order by "OPS" desc) as ranking,
	"OPS",
	"AVG",
	"OBP",
	"SLG",
	"sOPS+",
	"tOPS+"
from 
	mlb_qualified_batters_2006_2015_bases_occupied splits
where
	"Split" = 'RISP'
order by
	"OPS" desc
limit
	10;

-- Who were the best hitters by OPS with the bases empty in this sample, by season?
WITH ranked_ops AS (
    SELECT
        "Player",
        "Season",
        "PA",
        "PAtot",
        "OPS",
        "AVG",
        "OBP",
        "SLG",
        "sOPS+",
        "tOPS+",
        RANK() OVER (
            PARTITION BY "Season"
            ORDER BY "OPS" DESC
        ) AS r
    FROM mlb_qualified_batters_2006_2015_bases_occupied
    WHERE "Split" = '---'
)
SELECT
    "Player",
    "Season",
    "PA",
    "PAtot",
    round(100 * "PA" / "PAtot", 1) as Pct_Total,
    "OPS",
    "AVG",
    "OBP",
    "SLG",
    "sOPS+",
    "tOPS+"
FROM ranked_ops
WHERE r <= 5
ORDER BY
    "Season",
    "OPS" DESC;

-- Who saw the largest difference between their OPS
-- with the bases empty vs. with men on base?
SELECT
    "Player",
    "Season",
    MAX(CASE WHEN "Split" = '---' THEN "OPS" END) AS ops_empty,
    MAX(CASE WHEN "Split" = 'Men On' THEN "OPS" END) AS ops_men_on,
    MAX(CASE WHEN "Split" = 'Men On' THEN "OPS" END)
  - MAX(CASE WHEN "Split" = '---' THEN "OPS" END)     AS ops_diff
FROM mlb_qualified_batters_2006_2015_bases_occupied
WHERE "Split" IN ('---', 'Men On')
GROUP BY
    "Player",
    "Season"
HAVING
    MAX(CASE WHEN "Split" = '---' THEN "OPS" END) IS NOT NULL
AND MAX(CASE WHEN "Split" = 'Men On' THEN "OPS" END) IS NOT NULL
ORDER BY
    ops_diff DESC
LIMIT 20;

SELECT
    "Player",
    "Season",
    MAX(CASE WHEN "Split" = '---' THEN "OPS" END) AS ops_empty,
    MAX(CASE WHEN "Split" = 'Men On' THEN "OPS" END) AS ops_men_on,
    MAX(CASE WHEN "Split" = 'Men On' THEN "OPS" END)
  - MAX(CASE WHEN "Split" = '---' THEN "OPS" END)     AS ops_diff
FROM mlb_qualified_batters_2006_2015_bases_occupied
WHERE "Split" IN ('---', 'Men On')
  AND "Season" = 2009
GROUP BY
    "Player",
    "Season"
HAVING
    MAX(CASE WHEN "Split" = '---' THEN "OPS" END) IS NOT NULL
AND MAX(CASE WHEN "Split" = 'Men On' THEN "OPS" END) IS NOT NULL
ORDER BY
    ops_diff
LIMIT 20;

-- Who's production with men on base was elevated the most?
select
	"Player",
	"Season",
	"Split",
	"tOPS+",
	"sOPS+",
	"AVG",
	"OBP",
	"SLG"
from
	mlb_qualified_batters_2006_2015_bases_occupied
where
	"Split" = 'Men On'
order by
	"tOPS+" desc;

-- Who's production with RISP was elevated the most?
select
	splits."Player",
	splits."Season",
	splits."Split",
	batters."ops" as season_OPS,
	splits."tOPS+",
	splits."sOPS+",
	splits."AVG",
	splits."OBP",
	splits."SLG",
	splits."OPS"
from
	mlb_qualified_batters_2006_2015_bases_occupied splits
join
	mlb_qualified_batters_2006_2015 batters
on
	splits."Player-additional" = batters."Player-additional"
	and splits."Season" = batters."season"
where
	"Split" = 'RISP'
order by
	"tOPS+" desc;

-- Who's production with RISP crated the most?
select
	splits."Player",
	splits."Season",
	splits."Split",
	batters."ops" as season_OPS,
	splits."tOPS+",
	splits."sOPS+",
	splits."AVG",
	splits."OBP",
	splits."SLG",
	splits."OPS"
from
	mlb_qualified_batters_2006_2015_bases_occupied splits
join
	mlb_qualified_batters_2006_2015 batters
on
	splits."Player-additional" = batters."Player-additional"
	and splits."Season" = batters."season"
where
	"Split" = 'RISP'
order by
	"tOPS+";

-- Among player's with an .800+ OPS,
-- who's production with RISP crated the most?
select
	splits."Player",
	splits."Season",
	splits."Split",
	batters."ops" as season_OPS,
	splits."tOPS+",
	splits."sOPS+",
	splits."AVG",
	splits."OBP",
	splits."SLG",
	splits."OPS"
from
	mlb_qualified_batters_2006_2015_bases_occupied splits
join
	mlb_qualified_batters_2006_2015 batters
on
	splits."Player-additional" = batters."Player-additional"
	and splits."Season" = batters."season"
where
	splits."Split" = 'RISP'
	and batters."ops" >= .800
order by
	"tOPS+";

-- Among player's with a sub-.700 OPS,
-- who's production with RISP elevated the most?
select
	splits."Player",
	splits."Season",
	splits."Split",
	batters."ops" as season_OPS,
	splits."tOPS+",
	splits."sOPS+",
	splits."AVG",
	splits."OBP",
	splits."SLG",
	splits."OPS"
from
	mlb_qualified_batters_2006_2015_bases_occupied splits
join
	mlb_qualified_batters_2006_2015 batters
on
	splits."Player-additional" = batters."Player-additional"
	and splits."Season" = batters."season"
where
	splits."Split" = 'RISP'
	and batters."ops" < .700
order by
	"tOPS+" desc;

-- How many batters in the sample had an OPS north of .800,
-- and a tOPS+ south of 100 with RISP?
with underperformers as (
	select
		b.player,
		b.season,
		b.ops,
		s."tOPS+" 
	from
		mlb_qualified_batters_2006_2015 b
	join
		mlb_qualified_batters_2006_2015_bases_occupied s
	on
		b."Player-additional" = s."Player-additional"
		and b.season =s."Season"
	where
		b.ops >= .800
		and s."tOPS+" < 100
		and s."Split" = 'RISP'
)
select
	count(*) as count
from
	underperformers;

-- How many batters in the sample had an OPS south of .700,
-- and a tOPS+ north of 100 with RISP?
with overperformers as (
	select
		b.player,
		b.season,
		b.ops,
		s."tOPS+" 
	from
		mlb_qualified_batters_2006_2015 b
	join
		mlb_qualified_batters_2006_2015_bases_occupied s
	on
		b."Player-additional" = s."Player-additional"
		and b.season =s."Season"
	where
		b.ops < .700
		and s."tOPS+" >= 100
		and s."Split" = 'RISP'
)
select
	count(*) as count
from
	overperformers;

-- On average, how much does batter's
-- Slash Line and OPS w/ RISP differ from their season OPS?
with paired_batters as (
	select
		b.player,
		b.season,
		s."Split",
		abs(b.ba - s."AVG") as avg_diff,
		abs(b.obp - s."OBP") as obp_diff,
		abs(b.slg - s."SLG") as slg_diff,
		abs(b.ops - s."OPS") as ops_diff 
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
	AVG(avg_diff) as avg_abs_diff,
	AVG(obp_diff) as obp_abs_diff,
	AVG(slg_diff) as slg_abs_diff,
	AVG(ops_diff) as ops_abs_diff
from
	paired_batters;

WITH diffs AS (
    SELECT
        ABS(b.ops - s."OPS") AS ops_diff
    FROM mlb_qualified_batters_2006_2015 b
    JOIN mlb_qualified_batters_2006_2015_bases_occupied s
        ON b."Player-additional" = s."Player-additional"
       AND b.season = s."Season"
    WHERE s."Split" = 'RISP'
)
SELECT
    AVG(ops_diff)                                           AS mean_diff,
    STDDEV(ops_diff) / SQRT(COUNT(*))                       AS std_error,
    AVG(ops_diff) - 1.96 * STDDEV(ops_diff) / SQRT(COUNT(*)) AS ci_lower,
    AVG(ops_diff) + 1.96 * STDDEV(ops_diff) / SQRT(COUNT(*)) AS ci_upper
FROM diffs;

WITH diffs AS (
    SELECT
        ABS(b.ba - s."AVG") AS avg_diff
    FROM mlb_qualified_batters_2006_2015 b
    JOIN mlb_qualified_batters_2006_2015_bases_occupied s
        ON b."Player-additional" = s."Player-additional"
       AND b.season = s."Season"
    WHERE s."Split" = 'RISP'
)
SELECT
    AVG(avg_diff)                                           AS mean_diff,
    STDDEV(avg_diff) / SQRT(COUNT(*))                       AS std_error,
    AVG(avg_diff) - 1.96 * STDDEV(avg_diff) / SQRT(COUNT(*)) AS ci_lower,
    AVG(avg_diff) + 1.96 * STDDEV(avg_diff) / SQRT(COUNT(*)) AS ci_upper
FROM diffs;

select
        b."Player-additional" as player_id,
        b.player,
        b.season,
        abs(b."wOBA" - s."wOBA") as abs_diff_woba
    from
        mlb_qualified_batters_2006_2015 b
    join
        mlb_qualified_batters_2006_2015_bases_occupied s
    on
        b."Player-additional" = s."Player-additional"
        and b.season = s."Season"
    where
        s."Split" = 'RISP'
