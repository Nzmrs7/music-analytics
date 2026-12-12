-- Rows returned = failures: two versions of one artist valid at the same moment.
select a.artist_mbid, a.valid_from, b.valid_from as other_valid_from
from {{ ref('dim_artist') }} as a
join {{ ref('dim_artist') }} as b
    on a.artist_mbid = b.artist_mbid
    and a.artist_key <> b.artist_key
    and a.valid_from < b.valid_to
    and b.valid_from < a.valid_to
