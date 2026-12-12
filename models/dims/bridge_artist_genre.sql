-- Artist version x genre, weighted by tag votes. Weights add up to 1 per artist version, so
-- summing listens x weight by genre never counts a listen twice.
with genre_tags as (
    select
        md5(concat(artist_mbid, '|', cast(valid_from as string))) as artist_key,
        genre_mbid as genre_key,
        sum(tag_count) as votes
    from {{ ref('stg_artist_tags') }}
    where genre_mbid is not null
    group by 1, 2
)

select
    artist_key,
    genre_key,
    votes / sum(votes) over (partition by artist_key) as weight
from genre_tags
