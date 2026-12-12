-- Artist versions from silver (SCD2). The first version of each artist is stretched back to
-- 1900: silver's valid_from is when we first *fetched* the artist, but listens from before
-- that still belong to it.
select
    artist_mbid,
    artist_name,
    artist_type,
    area,
    begin_year,
    end_year,
    gender,
    tags,
    case
        when row_number() over (partition by artist_mbid order by valid_from) = 1
            then timestamp'1900-01-01 00:00:00'
        else valid_from
    end as valid_from,
    valid_to,
    is_current
from {{ source('silver', 'artists') }}
