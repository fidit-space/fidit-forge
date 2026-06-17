<img src="https://r2cdn.perplexity.ai/pplx-full-logo-primary-dark%402x.png" style="height:64px;margin-right:32px"/>

# Draft concrete shell scripts (refresh-local.sh, anonymization pipeline) you can drop into your next project.

Here are two drop‑in shell scripts you can adapt for enterprise projects:

- `sanitize-prod-db.sh` – runs the anonymization pipeline on a **clone/read‑replica** of production and produces a sanitized SQL dump.
- `refresh-local.sh` – runs on developer machines to pull the latest **sanitized** dump + uploads and wire it to local URLs without touching local config.

Both assume WP‑CLI is installed and available as `wp`.[^1][^2][^3]

***

## 1. `sanitize-prod-db.sh` – anonymized dump pipeline

This script is designed to run **inside the production network** (CI job or ops bastion), against a **clone/read‑replica** of the production DB, not the live primary.[^4][^5]

It uses the `williarin/wordpress-anonymizer` Docker image to scrub base and WooCommerce PII and then exports a compressed sanitized dump.[^4]

```bash
#!/usr/bin/env bash
#
# sanitize-prod-db.sh
#
# Run this on a production-side host (CI runner or bastion) that:
#  - Can reach the CLONE/READ-REPLICA MySQL instance for the WordPress site
#  - Has Docker and WP-CLI installed
#
# WARNING: Never point this at the primary production DB. Always a clone/replica.
#          This script anonymizes data IN-PLACE on the clone, then exports it.

set -euo pipefail

### CONFIG #####################################################################

# WordPress install path on this host (where wp-cli will run)
WP_PATH="/var/www/html"

# Connection details for the CLONE/READ-REPLICA database (NOT the primary)
DB_HOST="127.0.0.1"
DB_PORT="3306"
DB_NAME="wp_clone"
DB_USER="wp_clone_user"
DB_PASS="CHANGE_ME"

# URL that production uses internally (pre-anonymization and pre-relocation)
PROD_URL="https://www.example.com"

# Neutral "sanitized" URL baked into the dump;
# local/staging environments will replace this with their own URL later.
SANITIZED_URL="https://example.sanitized"

# Output location for the sanitized dump (ideally on a mounted volume or NFS)
OUTPUT_DIR="/data/wp-sanitized-dumps"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
OUTPUT_FILE="${OUTPUT_DIR}/prod_sanitized_${TIMESTAMP}.sql"
OUTPUT_FILE_GZ="${OUTPUT_FILE}.gz"

# Docker image for wordpress-anonymizer
ANON_IMAGE="williarin/wordpress-anonymizer:latest"

# Optional: S3 or other object storage upload (comment out if not needed)
UPLOAD_TO_S3=false
S3_BUCKET="s3://my-company-sanitized-dumps"

###############################################################################

echo "==> Creating output directory if missing: ${OUTPUT_DIR}"
mkdir -p "${OUTPUT_DIR}"

echo "==> Backing up clone DB BEFORE anonymization (safety snapshot)"
cd "${WP_PATH}"

# Safety backup of the clone DB
wp db export "${OUTPUT_DIR}/pre_anon_backup_${TIMESTAMP}.sql" --allow-root

echo "==> Running wordpress-anonymizer Docker against CLONE DB (IN-PLACE) ..."
# See official usage: docker run --rm -e DATABASE_URL='mysql://user:pass@host:port/db?serverVersion=8.0&charset=utf8mb4' williarin/wordpress-anonymizer
DATABASE_URL="mysql://${DB_USER}:${DB_PASS}@${DB_HOST}:${DB_PORT}/${DB_NAME}?serverVersion=8.0&charset=utf8mb4"

docker run --rm \
  -e "DATABASE_URL=${DATABASE_URL}" \
  "${ANON_IMAGE}"

echo "==> Anonymization complete on CLONE DB. Exporting sanitized dump ..."

# At this point the clone DB is anonymized.
# Now replace the original prod URL with a neutral SANITIZED_URL and export.
wp search-replace "${PROD_URL}" "${SANITIZED_URL}" --all-tables --skip-columns=guid --allow-root --quiet
wp db export "${OUTPUT_FILE}" --allow-root

echo "==> Compressing sanitized dump ..."
gzip -f "${OUTPUT_FILE}"

if [ "${UPLOAD_TO_S3}" = true ]; then
  echo "==> Uploading ${OUTPUT_FILE_GZ} to ${S3_BUCKET}"
  aws s3 cp "${OUTPUT_FILE_GZ}" "${S3_BUCKET}/"
fi

echo "==> Done. Sanitized dump at: ${OUTPUT_FILE_GZ}"
```

**Key points:**

- Uses WP‑CLI for export and search/replace following standard patterns (`wp db export`, `wp search-replace`).[^2][^6][^3][^1]
- Anonymization step uses `williarin/wordpress-anonymizer` exactly as documented (`docker run --rm -e DATABASE_URL=... williarin/wordpress-anonymizer`).[^4]
- Emits `SANITIZED_URL` so downstream environments only need to replace that URL with their own.[^7][^3]

If you prefer a pure WP‑CLI approach, you can replace the Docker anonymizer call with `wp pii-scrub` from the `psycle-pii-scrub` plugin, which registers a `wp pii-scrub` command to scrub common PII fields.[^8]

***

## 2. `refresh-local.sh` – developer “pull sanitized prod” script

This script runs on **local dev machines**. It:

1. Downloads the latest sanitized dump (e.g., from S3 or a shared directory).
2. Resets the local DB and imports the dump via WP‑CLI.[^6][^1][^2]
3. Replaces the neutral `SANITIZED_URL` with the local dev URL.[^3][^7]
4. Optionally syncs sanitized uploads using `rsync`.[^9][^7]
```bash
#!/usr/bin/env bash
#
# refresh-local.sh
#
# Run this on a developer machine to:
#  - Download latest sanitized DB dump
#  - Reset and import the local DB
#  - Update URLs to local
#  - Optionally sync sanitized uploads
#
# Assumes:
#  - Local WordPress install and wp-cli are available
#  - Local wp-config-local.php defines DB creds, WP_HOME, WP_SITEURL
#  - Sanitized dumps are produced by sanitize-prod-db.sh

set -euo pipefail

### CONFIG #####################################################################

# Path to local WordPress install
WP_PATH="/var/www/project.local"

# Local WP URL (will be stored in config, and also used for search-replace)
LOCAL_URL="http://project.local"

# The neutral URL baked into the sanitized dump
SANITIZED_URL="https://example.sanitized"

# Where sanitized dumps are available (pick one approach)
# Option A: S3 bucket (requires awscli)
USE_S3=true
S3_BUCKET="s3://my-company-sanitized-dumps"
# Or option B: shared network path (NFS, SMB, etc.)
USE_SHARED_PATH=false
SHARED_PATH="/mnt/sanitized-dumps"

# Local path to store downloaded dump
LOCAL_DUMP_DIR="${WP_PATH}/.sanitized-dumps"
mkdir -p "${LOCAL_DUMP_DIR}"

# How many dumps to keep locally
KEEP_LOCAL_DUMPS=3

# Uploads sync settings (sanitized uploads bucket or staging server)
SYNC_UPLOADS=true

# Option A: rsync from a sanitized uploads server
UPLOADS_SOURCE_SSH="[email protected]"
UPLOADS_SOURCE_PATH="/var/www/staging.example.com/wp-content/uploads/"

# Option B: rclone or other tool from sanitized bucket
# (leave commented if using rsync)
# RCLONE_REMOTE="sanitized-uploads:"
# RCLONE_PATH="project/uploads/"

# Local uploads path
LOCAL_UPLOADS_PATH="${WP_PATH}/wp-content/uploads/"

###############################################################################

cd "${WP_PATH}"

# Helper to pick latest dump from S3 or shared path
get_latest_dump_s3() {
  echo "==> Fetching latest sanitized dump from S3: ${S3_BUCKET}"
  latest_file="$(aws s3 ls "${S3_BUCKET}/" | sort | tail -n 1 | awk '{print $4}')"
  if [ -z "${latest_file}" ]; then
    echo "ERROR: No dumps found in ${S3_BUCKET}" >&2
    exit 1
  fi
  echo "    Latest: ${latest_file}"
  aws s3 cp "${S3_BUCKET}/${latest_file}" "${LOCAL_DUMP_DIR}/${latest_file}"
  echo "${LOCAL_DUMP_DIR}/${latest_file}"
}

get_latest_dump_shared() {
  echo "==> Fetching latest sanitized dump from ${SHARED_PATH}"
  latest_file="$(ls -1 "${SHARED_PATH}"/*.sql.gz | sort | tail -n 1)"
  if [ -z "${latest_file}" ]; then
    echo "ERROR: No dumps found in ${SHARED_PATH}" >&2
    exit 1
  fi
  cp "${latest_file}" "${LOCAL_DUMP_DIR}/"
  echo "${LOCAL_DUMP_DIR}/$(basename "${latest_file}")"
}

echo "==> Locating latest sanitized dump ..."
if [ "${USE_S3}" = true ]; then
  DUMP_PATH="$(get_latest_dump_s3)"
elif [ "${USE_SHARED_PATH}" = true ]; then
  DUMP_PATH="$(get_latest_dump_shared)"
else
  echo "ERROR: Neither USE_S3 nor USE_SHARED_PATH is enabled." >&2
  exit 1
fi

echo "==> Using dump: ${DUMP_PATH}"

# Housekeeping: keep only last N dumps
echo "==> Cleaning up old local dumps (keep ${KEEP_LOCAL_DUMPS}) ..."
ls -1t "${LOCAL_DUMP_DIR}"/*.sql* 2>/dev/null | tail -n +$((KEEP_LOCAL_DUMPS+1)) | xargs -r rm -f

# Decompress if needed
if [[ "${DUMP_PATH}" == *.gz ]]; then
  echo "==> Decompressing dump ..."
  gunzip -f "${DUMP_PATH}"
  DUMP_PATH="${DUMP_PATH%.gz}"
fi

echo "==> Resetting local database (wp db reset --yes) ..."
wp db reset --yes

echo "==> Importing sanitized dump into local DB ..."
wp db import "${DUMP_PATH}"

echo "==> Replacing SANITIZED_URL with LOCAL_URL in DB ..."
# First run a dry-run for safety
wp search-replace "${SANITIZED_URL}" "${LOCAL_URL}" --all-tables --skip-columns=guid --dry-run
read -r -p "Proceed with URL replacement? [y/N]: " confirm
if [[ "${confirm}" =~ ^([yY][eE][sS]|[yY])$ ]]; then
  wp search-replace "${SANITIZED_URL}" "${LOCAL_URL}" --all-tables --skip-columns=guid
else
  echo "URL replacement cancelled. You may need to fix URLs manually."
fi

echo "==> Applying local-only tweaks (deactivating heavy/unsafe plugins) ..."
# Example: disable object cache, page cache, analytics on local
# Adjust plugin slugs as needed per project
wp plugin deactivate \
  w3-total-cache \
  wp-rocket \
  wordfence \
  jetpack \
  --skip-plugins --skip-themes || true

# Optional: ensure site is not indexable
wp option update blog_public 0

if [ "${SYNC_UPLOADS}" = true ]; then
  echo "==> Syncing sanitized uploads to local ..."
  mkdir -p "${LOCAL_UPLOADS_PATH}"

  # Option A: rsync from staging/sanitized server
  rsync -az --delete \
    "${UPLOADS_SOURCE_SSH}:${UPLOADS_SOURCE_PATH}" \
    "${LOCAL_UPLOADS_PATH}"

  # Option B: if using rclone (uncomment and adjust)
  # rclone sync "${RCLONE_REMOTE}${RCLONE_PATH}" "${LOCAL_UPLOADS_PATH}"
fi

echo "==> Local refresh complete. Visit: ${LOCAL_URL}"
```

**What this script bakes in:**

- It uses the standard WP‑CLI DB reset/import flow (`wp db reset --yes`, `wp db import`) shown in Flywheel, Pagely, and other docs.[^1][^2][^7]
- It uses `wp search-replace` with `--skip-columns=guid` and a `--dry-run` pass before applying, aligning with best‑practice examples.[^10][^3][^1]
- Uploads sync uses the same pattern as common alias‑based WP‑CLI/rsync workflows.[^9][^7]

***

## 3. Optional: pure WP‑CLI anonymization for smaller sites

If you don’t want Docker in the anonymization step, you can combine `wp search-replace` and `wp pii-scrub` instead:

```bash
# Example snippet to drop into sanitize-prod-db.sh in place of Docker step

echo "==> Backing up clone DB BEFORE anonymization (safety snapshot)"
wp db export "${OUTPUT_DIR}/pre_anon_backup_${TIMESTAMP}.sql" --allow-root

echo "==> Running PII scrub via psycle-pii-scrub WP-CLI command ..."
# Requires psycle-pii-scrub plugin installed and active on this clone
wp pii-scrub --allow-root

echo "==> Replacing prod URL with SANITIZED_URL ..."
wp search-replace "${PROD_URL}" "${SANITIZED_URL}" --all-tables --skip-columns=guid --allow-root

echo "==> Exporting sanitized DB ..."
wp db export "${OUTPUT_FILE}" --allow-root
gzip -f "${OUTPUT_FILE}"
```

The `psycle-pii-scrub` plugin provides the `wp pii-scrub` command to automatically detect major plugins (BuddyPress, WooCommerce) and scrub PII in user and meta tables.[^8]

***

If you tell me your typical hosting stack (Kinsta, WP Engine, bare VPS, Kubernetes/Docker), I can refine these scripts with real paths, sample S3 bucket names, and plugin slugs so you can reuse them as your standard “Enterprise WordPress Dev Lab” toolkit on Upwork.
<span style="display:none">[^11][^12][^13][^14][^15][^16]</span>

<div align="center">⁂</div>

[^1]: https://getflywheel.com/wordpress-support/import-a-database-via-wp-cli/

[^2]: https://grn.dk/wp-cli-tips-and-tricks

[^3]: https://wp-kama.com/handbook/wp-cli/wp/search-replace

[^4]: https://github.com/williarin/wordpress-anonymizer

[^5]: https://plugins.internetmanagers.nl/database-anonymization/user-manual-introduction/run-anonymization/

[^6]: https://tarovlog.com/2021/06/13/wp-cli-db-import/

[^7]: https://help.seravo.com/en/articles/409266-migration-method-2-ssh-wp-cli

[^8]: https://packagist.org/packages/psycle-wordpress-plugins/psycle-pii-scrub

[^9]: https://discourse.roots.io/t/leveraging-wp-cli-aliases-in-your-wordpress-development-workflow/8414

[^10]: https://gist.github.com/sebastianmoran-mainwp/af324dc7633843c733c77077a871f73c

[^11]: https://www.youtube.com/watch?v=qR9ckKFRGps

[^12]: https://qiita.com/naokazuterada/items/2e71c722917ce800c048

[^13]: https://support.pagely.com/hc/en-us/articles/203339430-WP-CLI-Database-Commands

[^14]: https://hiddenhat.press/migrating-the-wordpress-database-with-wp-cli/

[^15]: https://hub.docker.com/r/bitnami/wordpress

[^16]: https://hub.docker.com/_/wordpress

