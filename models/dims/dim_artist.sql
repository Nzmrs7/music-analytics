-- One row per artist version. artist_key identifies the version; facts point at the version
-- that was valid when the listen happened.
with versions as (
    select
        md5(concat(artist_mbid, '|', cast(valid_from as string))) as artist_key,
        artist_mbid,
        artist_name,
        artist_type,
        area,
        begin_year,
        end_year,
        gender,
        valid_from,
        valid_to,
        is_current
    from {{ ref('stg_artists') }}
),

primary_genre as (
    -- the genre with the most votes (ties: alphabetical)
    select artist_mbid, valid_from, tag as primary_genre
    from (
        select
            artist_mbid,
            valid_from,
            tag,
            row_number() over (
                partition by artist_mbid, valid_from order by tag_count desc, tag
            ) as rn
        from {{ ref('stg_artist_tags') }}
        where genre_mbid is not null
    )
    where rn = 1
)

select
    v.artist_key,
    v.artist_mbid,
    v.artist_name,
    v.artist_type,
    v.area,
    v.begin_year,
    v.end_year,
    v.gender,
    coalesce(g.primary_genre, 'unknown') as primary_genre,
    v.valid_from,
    v.valid_to,
    v.is_current
from versions as v
left join primary_genre as g
    on v.artist_mbid = g.artist_mbid and v.valid_from = g.valid_from

union all

-- listens whose artist we don't know (no MBID, or not fetched yet) point here
select
    '-1' as artist_key,
    cast(null as string) as artist_mbid,
    'Unknown artist' as artist_name,
    cast(null as string) as artist_type,
    cast(null as string) as area,
    cast(null as bigint) as begin_year,
    cast(null as bigint) as end_year,
    cast(null as string) as gender,
    'unknown' as primary_genre,
    timestamp'1900-01-01 00:00:00' as valid_from,
    timestamp'9999-12-31 00:00:00' as valid_to,
    true as is_current
