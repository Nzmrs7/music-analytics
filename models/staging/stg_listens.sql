-- One row per listen, straight from silver, plus the columns every downstream model needs.
select
    user_name,
    listened_at,
    cast(listened_at as date) as listen_date,  -- UTC day
    recording_msid,
    recording_mbid,
    coalesce(recording_name, track_name) as track_name,
    artist_name,
    release_name,
    release_mbid,
    release_group_mbid,
    artist_mbids,
    -- first credited artist; size() check because [0] on an empty array fails in ANSI mode
    case when size(artist_mbids) > 0 then artist_mbids[0] end as primary_artist_mbid,
    mbid_source,
    duration_ms,
    music_service,
    submission_client
from {{ source('silver', 'listens') }}
