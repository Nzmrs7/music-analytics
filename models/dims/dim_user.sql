-- Listeners, by hashed key only: gold never shows a ListenBrainz username.
select
    sha2(user_name, 256) as user_key,
    min(listened_at) as first_listen_at,
    max(listened_at) as last_listen_at,
    count(*) as listen_count
from {{ ref('stg_listens') }}
group by user_name
