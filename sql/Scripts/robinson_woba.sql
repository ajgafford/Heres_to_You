-- Test the connection.
select
	*
from
	mlb_woba_constants;

-- I want to derive wOBA for all players in the sample.
-- Starting with the season table!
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

-- Test the result.
select
	player,
	season,
	"wOBA"
from
	mlb_qualified_batters_2006_2015
order by
	"wOBA" desc;

-- Success!
-- Now, the splits table!
alter table 
	mlb_qualified_batters_2006_2015_bases_occupied
add column 
	"wOBA" DECIMAL(6,4);

update 
	mlb_qualified_batters_2006_2015_bases_occupied b
set "wOBA" =
    (
        (b."BB" - b."IBB") * w."wBB" +
        b."HBP" * w."wHBP" +
        (b."H" - b."2B" - b."3B" - b."HR") * w."w1B"  +
        b."2B" * w."w2B"  +
        b."3B" * w."w3B"  +
        b."HR" * w."wHR" 
    )
    /
    nullif(
        b."AB" + b."BB" - b."IBB" + b."HBP" + b."SF",
        0
    )
from
	mlb_woba_constants w
where 
	b."Season" = w."Season";

-- Test the result.
select
	"Player",
	"Season",
	"Split",
	"wOBA"
from
	mlb_qualified_batters_2006_2015_bases_occupied
order by
	"wOBA" desc;