-- Rows returned = failures: the fact must have exactly one row per silver listen
-- (a broken point-in-time join would drop or duplicate listens).
select f.n as fact_rows, s.n as silver_rows
from (select count(*) as n from {{ ref('fact_listen') }}) as f
cross join (select count(*) as n from {{ source('silver', 'listens') }}) as s
where f.n <> s.n
