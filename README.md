# neocloud-catalog-backend

Opt-in collection of run records for [neocloud-catalog](https://github.com/fishing-agents/neocloud-catalog). Operators who choose to share send `run-record/v1` batches; moderators review them; only approved data from enough independent installs is published, once a day, as an open dataset (CC-BY-4.0) that anyone can use.

Nothing is collected without opting in: the catalog reporter is off by default, and sending requires an account with a confirmed email, a registered install and its token. What is sent, checked, published and kept is stated on the public `/data-use` page.

Design: `docs/specs/2026-10-12-neocloud-catalog-backend.md` in the neocloud workspace.

## How it works

1. **Install.** A contributor signs up, confirms their email, and registers an install under their team. The install's ingest token is shown once and stored only as a SHA-256 digest.
2. **Ingest.** The reporter posts batches to `POST /ingest/v1/batches`. A batch is validated against `config/schemas/run-record.v1.json` (vendored from `neocloud-catalog/runrecord`) and stored atomically; a resent `record_id` is a duplicate, not a new record. Batches may stop arriving at any time; nothing tracks or alerts on absence.
3. **Review.** A new install is approved by a moderator. Its batches wait for review until it has 3 approved batches (and none rejected); after that they are approved automatically unless a check flags them (a value 3x away from the published median, or a failure share above 50 %).
4. **Publish.** Daily, approved records of approved installs from the last 90 days are aggregated per configuration. A configuration is published only with at least 5 approved installs, each reduced to its own median first, so one install can neither be identified nor move a value by sending more. The threshold counts installs, not operators: moderator approval of each install is the only guard against one operator registering several, so moderators should approve installs, not just accounts.
5. **Retention.** Raw records and batches are deleted after 90 days (records observed earlier are refused); rejected batches are kept so they keep withholding trust; datasets are kept.

## Ingest API

```
POST /ingest/v1/batches
Authorization: Bearer <install token>
Content-Type: application/json
Content-Encoding: gzip   (optional)

{"records": [<run-record/v1>, ...]}
```

| Status | Meaning |
|---|---|
| 202 | Stored: `{submission_id, status, accepted, duplicates, next_report_after, sample_rate}` |
| 400 | Body is not JSON or not valid gzip |
| 401 / 403 | Unknown token / suspended install |
| 409 | A concurrent batch carried the same records; retry |
| 413 | More than 2 MiB decompressed |
| 422 | Invalid batch, nothing stored: `{error, details: [{index, record_id, errors}]}` |
| 429 | Throttled (60/hour per token, 300/hour per IP) or ingest paused; honour `Retry-After` |

At most 1000 records per batch. `next_report_after` and `sample_rate` let the service pace the whole fleet without a reporter release.

## Dataset

- `GET /datasets/latest.json`: the current dataset (`observed-performance/v1`), cacheable with an ETag. Its `sha256` identifies the content (computed over the canonical body without `version` and `sha256`); it is not a checksum of the served bytes.
- `GET /datasets/<version>.json`: an immutable earlier version.
- `GET /datasets.json`: the version index.

Each bucket carries the configuration (model, quantization, backend and version, GPU model and count, nodes, context bucket, workload and concurrency), the number of installs and records, p25/p50/p75 of output and total tokens/s, TTFT p50 and inter-token latency p50, and the failure share by class.

## Moderation

Moderators are confirmed accounts whose email is listed in `DEVELOPER_EMAILS`. They use the admin at `/admin/avo`: approve or suspend installs, trust an install, approve or reject batches (with a note), and publish a dataset on demand. Background jobs are visible at `/developers/jobs`.

## Configuration

| Variable | Default | Purpose |
|---|---|---|
| `DATABASE_URL` | | Postgres; holds the app, Solid Queue, Solid Cache and Solid Cable tables |
| `SECRET_KEY_BASE` | | Rails secret |
| `BASE_URL` | | Public URL |
| `DEVELOPER_EMAILS` | | Moderators, comma-separated |
| `POSTMARK_API_TOKEN` or `MAILGUN_SMTP_*` | | Confirmation emails |
| `SOLID_QUEUE_IN_PUMA` | | `true` runs the job worker inside Puma (one process) |
| `HIDE_EXAMPLES` | | `true` hides Bullet Train's example resources |
| `INGEST_PAUSED` | `false` | Answer every batch with 429 |
| `INGEST_SAMPLE_RATE` | `1.0` | Returned to reporters |
| `INGEST_REPORT_INTERVAL_SECONDS` | `86400` | Basis of `next_report_after` |
| `INGEST_RETRY_AFTER_SECONDS` | `3600` | `Retry-After` while paused |

## Running

There is no Redis: one container and one Postgres database.

**Development** (Bullet Train's dev image, no local Ruby needed):

```
docker run --rm -it --network host -v "$PWD":/rails -w /rails \
  -e DATABASE_HOST=127.0.0.1 -e DATABASE_USERNAME=postgres -e PGPASSWORD=postgres \
  ghcr.io/bullet-train-co/bullet_train/dev:1.45.1 sh -c 'bin/setup && bin/dev'
```

**Tests:** `bin/rails test` (system tests need Chrome: `bin/rails test:system`).

**Kubernetes:** `charts/neocloud-catalog-backend` (Deployment with Puma and Solid Queue, a pre-install/pre-upgrade migrate Job, Service, optional Ingress). Create the Secret named by `existingSecret` with `DATABASE_URL`, `SECRET_KEY_BASE` and the mail settings, then:

```
docker build --build-arg BULLET_TRAIN_VERSION=1.45.1 -t <registry>/neocloud-catalog-backend:<tag> .
helm install catalog-backend charts/neocloud-catalog-backend \
  --set baseURL=https://runs.example.org --set 'moderators={you@example.org}' \
  --set image.repository=<registry>/neocloud-catalog-backend --set image.tag=<tag>
```

The database can live on an existing Postgres server.

## Upgrading Bullet Train

The `bullet-train` remote is upstream (read-only). Upgrade one release tag at a time on a branch (`git fetch --tags bullet-train`, `git merge v<version>`), resolve `Gemfile.lock` with `git checkout HEAD -- Gemfile.lock && bundle install`, run the tests, then merge. Local deviations from the starter to keep in mind: Sidekiq and Redis are replaced by Solid Queue, Solid Cache and Solid Cable (`db/migrate/20261012000000_create_solid_tables.rb`), and Devise `confirmable` is enabled.

## Licence

MIT, as the Bullet Train starter it is built on. Published datasets are CC-BY-4.0.
