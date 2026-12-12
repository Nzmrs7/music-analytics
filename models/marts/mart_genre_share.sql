-- Share of listens per genre per month, through the weighted bridge (no double counting).
with weighted as (
    select
        d.month_start,
        b.genre_key,
        sum(b.weight) as weighted_listens
    from {{ ref('fact_listen') }} as f
    join {{ ref('bridge_artist_genre') }} as b on f.artist_key = b.artist_key
    join {{ ref('dim_date') }} as d on f.date_key = d.date_key
    group by d.month_start, b.genre_key
)

select
    w.month_start,
    w.genre_key,
    g.genre_name,
    w.weighted_listens,
    w.weighted_listens / sum(w.weighted_listens) over (partition by w.month_start) as share
from weighted as w
join {{ ref('dim_genre') }} as g on w.genre_key = g.genre_key
