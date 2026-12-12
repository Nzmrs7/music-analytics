-- MusicBrainz genres seen in artist tags.
select
    genre_mbid as genre_key,
    min(tag) as genre_name
from {{ ref('stg_artist_tags') }}
where genre_mbid is not null
group by genre_mbid
