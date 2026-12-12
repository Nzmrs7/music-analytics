-- Rows returned = failures: an artist with no current version, or more than one.
select artist_mbid, count_if(is_current) as current_versions
from {{ ref('dim_artist') }}
where artist_mbid is not null
group by artist_mbid
having count_if(is_current) <> 1
