-- One row per listen. The artist is joined point-in-time: the version valid at listened_at.
select
    md5(concat_ws('|', l.user_name, cast(l.listened_at as string), l.recording_msid)) as listen_key,
    sha2(l.user_name, 256) as user_key,
    l.listen_date as date_key,
    coalesce(a.artist_key, '-1') as artist_key,
    l.listened_at,
    l.recording_msid,
    l.recording_mbid,
    l.track_name,
    l.artist_name as submitted_artist_name,
    l.release_name,
    l.mbid_source,
    l.duration_ms,
    l.music_service
from {{ ref('stg_listens') }} as l
left join {{ ref('dim_artist') }} as a
    on l.primary_artist_mbid = a.artist_mbid
    and l.listened_at >= a.valid_from
    and l.listened_at < a.valid_to
