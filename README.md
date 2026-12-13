# music-analytics

Gold layer for the music domain: a **dbt** project that turns the silver tables into a star schema and marts for analysts.

```
music-data-platform  →  landing  →  medallion-framework  →  silver  →  music-analytics (this repo)
(ListenBrainz → files)               (files → bronze → silver)          (silver → gold, dbt)
```

This repo is owned by analysts. It reads silver and writes `music.gold`; it never touches landing, bronze or the framework code.

## The interface: silver

Gold reads two tables, described by ODCS contracts in medallion-framework (`domains/music/silver/*.odcs.yaml`):

| Table | Grain |
|---|---|
| `music.silver.listens` | One row per listen (`user_name` + `listened_at` + `recording_msid`), typed and deduplicated |
| `music.silver.artists` | One row per artist **version** (SCD2: `valid_from`, `valid_to`, `is_current`) |

Gold relies only on the columns in those contracts. A breaking change to silver needs a new contract version first, so gold is never broken by surprise. They're declared as dbt sources in `models/sources.yml`.

## Models

| Layer | Model | Grain | Notes |
|---|---|---|---|
| staging (views) | `stg_listens` | Listen | Adds `listen_date` (UTC) and `primary_artist_mbid` (first credited artist) |
| | `stg_artists` | Artist version | First version stretched back to 1900 (see below) |
| | `stg_artist_tags` | Artist version × tag | Tag votes; tags with a `genre_mbid` are MusicBrainz genres |
| dims | `dim_artist` | Artist version | `artist_key` per version, `primary_genre`, plus **Unknown artist** (`-1`) |
| | `dim_genre` | Genre | From tags with a `genre_mbid` |
| | `bridge_artist_genre` | Artist version × genre | `weight` adds up to 1 per artist version |
| | `dim_user` | Listener | **Hashed** `user_key` only, never the username |
| | `dim_date` | Day | Every day from the first to the last listen |
| facts | `fact_listen` | Listen | Artist joined **point-in-time**: the version valid at `listened_at` |
| marts | `mart_top_artists` | Month × artist | Listens, listeners, rank; current artist name |
| | `mart_genre_share` | Month × genre | Weighted listens and share (no double counting) |
| | `mart_daily_listens` | Day | Listens, active users, distinct artists |

**Point-in-time join.** `fact_listen` uses the artist version where `valid_from <= listened_at < valid_to`. Silver's first `valid_from` is when the artist was first *fetched*, which is usually after many of its listens. So `stg_artists` stretches each artist's first version back to 1900, so earlier listens still find it.

**Genres without double counting.** An artist tagged 60% rock and 40% electronic adds 0.6 and 0.4 of each listen to those genres.

## Dashboard

**Music listening overview** (`dashboards/music_overview.lvdash.json`): an AI/BI dashboard over `music.gold`, deployed and published with the bundle (`resources/music_overview.dashboard.yml`). It shows headline numbers, listens and active listeners per day, top 15 artists for the latest month, genre share by month, and listens by day of week. It reads the gold tables live, so it's current as soon as `music-gold` finishes.

To change it, edit it in Databricks, then copy the result back into the repo, so the next deploy doesn't overwrite your edit: **⋮ → Export → .lvdash.json**, replace the file, then commit.

## Tests (`dbt build` runs them after each model)

- Keys are unique and not null; every fact key exists in its dimension (`models/schema.yml`)
- `tests/bridge_weights_add_up_to_one.sql`
- `tests/one_current_version_per_artist.sql`
- `tests/no_overlapping_artist_versions.sql`
- `tests/every_listen_kept.sql`: `fact_listen` has exactly one row per silver listen
- Source freshness: warns if silver hasn't been loaded for 2 days (`dbt source freshness`)

## How it runs

The **music-gold** job (`resources/music_gold.job.yml`) runs `dbt build` on a SQL warehouse.

- **Trigger:** none of its own. The **music-medallion** job in medallion-framework starts it as its last task (`run_job_task`), right after silver succeeds, and finds it by the name `music-gold`, so keep that name. A failed `dbt build` also fails the medallion run. You can still start it by hand with "Run now".
- **First deploy:** deploy this repo before medallion-framework, so the `music-gold` job exists when medallion-framework looks it up.
- **Deploy:** `.github/workflows/deploy.yml` deploys on every push to `main`.
- **CI:** `.github/workflows/ci.yml` runs `dbt parse` on every push and pull request.

### Setup (once)

In this repo's GitHub **Settings → Secrets and variables → Actions**:

| Name | Kind | Value |
|---|---|---|
| `DATABRICKS_HOST` | Secret | Workspace URL |
| `DATABRICKS_CLIENT_ID` | Variable | The `github-deploy` service principal's application ID |
| `DATABRICKS_CLIENT_SECRET` | Secret | That service principal's OAuth secret (OAuth M2M: exchanged for a 1-hour token) |
| `ALERT_EMAIL` | Variable | Who gets failure emails |
| `DATABRICKS_WAREHOUSE_ID` | **Variable** | **SQL Warehouses → your warehouse → Overview**: the ID in brackets after the name |

### Access for analysts

```sql
GRANT USE CATALOG ON CATALOG music TO `analysts`;
GRANT USE SCHEMA, SELECT ON SCHEMA music.silver TO `analysts`;
GRANT USE SCHEMA, SELECT ON SCHEMA music.gold TO `analysts`;
```

## Working on it

```bash
pip install "dbt-databricks>=1.9.0,<2.0.0"
export DATABRICKS_HOST=... DATABRICKS_TOKEN=... DATABRICKS_HTTP_PATH=/sql/1.0/warehouses/<id>
export DBT_PROFILES_DIR=.

dbt build                         # everything, with tests
dbt build --select mart_top_artists+   # one model and what depends on it
dbt docs generate && dbt docs serve    # documentation and lineage graph
```

`DATABRICKS_HTTP_PATH` is on the warehouse's **Connection details** tab.

The `local` target in `profiles.yml` runs the project on local Spark (needs `dbt-spark[session]`), with silver tables in a local metastore: `dbt build --target local --vars '{silver_catalog: null}'`.
