-- Listening activity per day (UTC), from our own listens.
select
    d.date_key,
    d.day_name,
    d.is_weekend,
    count(f.listen_key) as listen_count,
    count(distinct f.user_key) as active_users,
    count(distinct case when f.artist_key <> '-1' then f.artist_key end) as distinct_artists
from {{ ref('dim_date') }} as d
left join {{ ref('fact_listen') }} as f on f.date_key = d.date_key
group by d.date_key, d.day_name, d.is_weekend
