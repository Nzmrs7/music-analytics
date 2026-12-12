-- One row per artist version and tag. Tags with a genre_mbid are MusicBrainz genres.
select
    a.artist_mbid,
    a.valid_from,
    t.tag,
    t.genre_mbid,
    greatest(coalesce(t.count, 1), 1) as tag_count  -- votes; at least 1
from {{ ref('stg_artists') }} as a
lateral view explode(a.tags) tag_rows as t
