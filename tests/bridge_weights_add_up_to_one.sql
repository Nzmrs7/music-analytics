-- Rows returned = failures: an artist version whose genre weights don't add up to 1.
select artist_key, sum(weight) as total
from {{ ref('bridge_artist_genre') }}
group by artist_key
having abs(sum(weight) - 1) > 0.000001
