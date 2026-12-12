-- Listens and listeners per artist per month, ranked. Artist names are the current ones.
with monthly as (
    select
        d.month_start,
        a.artist_mbid,
        count(*) as listen_count,
        count(distinct f.user_key) as listener_count
    from {{ ref('fact_listen') }} as f
    join {{ ref('dim_artist') }} as a on f.artist_key = a.artist_key
    join {{ ref('dim_date') }} as d on f.date_key = d.date_key
    where a.artist_mbid is not null
    group by d.month_start, a.artist_mbid
)

select
    m.month_start,
    m.artist_mbid,
    cur.artist_name,
    cur.primary_genre,
    m.listen_count,
    m.listener_count,
    rank() over (partition by m.month_start order by m.listen_count desc) as listen_rank
from monthly as m
join {{ ref('dim_artist') }} as cur
    on m.artist_mbid = cur.artist_mbid and cur.is_current
