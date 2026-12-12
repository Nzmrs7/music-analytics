-- Every day from the first to the last listen.
with bounds as (
    select min(listen_date) as first_day, max(listen_date) as last_day
    from {{ ref('stg_listens') }}
)

select
    d as date_key,
    year(d) as year,
    quarter(d) as quarter,
    month(d) as month,
    date_format(d, 'MMMM') as month_name,
    cast(date_trunc('MONTH', d) as date) as month_start,
    weekofyear(d) as iso_week,
    dayofweek(d) as day_of_week,  -- 1 = Sunday
    date_format(d, 'EEEE') as day_name,
    dayofweek(d) in (1, 7) as is_weekend
from bounds
lateral view explode(sequence(first_day, last_day, interval 1 day)) days as d
