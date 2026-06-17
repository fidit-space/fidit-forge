#!/usr/bin/env bash
#
# refresh-local.sh
# Run this on a developer machine to pull sanitized dump and local environment.

set -euo pipefail

WP_PATH="/var/www/project.local"
LOCAL_URL="http://project.local"
SANITIZED_URL="https://example.sanitized"

SHARED_PATH="/mnt/sanitized-dumps"
LOCAL_DUMP_DIR="${WP_PATH}/.sanitized-dumps"
mkdir -p "${LOCAL_DUMP_DIR}"
KEEP_LOCAL_DUMPS=3

cd "${WP_PATH}"

echo "==> Fetching latest sanitized dump from ${SHARED_PATH}"
latest_file="$(ls -1 "${SHARED_PATH}"/*.sql.gz | sort | tail -n 1)"
if [ -z "${latest_file}" ]; then
  echo "ERROR: No dumps found in ${SHARED_PATH}" >&2
  exit 1
fi
cp "${latest_file}" "${LOCAL_DUMP_DIR}/"
DUMP_PATH="${LOCAL_DUMP_DIR}/$(basename "${latest_file}")"

echo "==> Cleaning up old local dumps ..."
ls -1t "${LOCAL_DUMP_DIR}"/*.sql* 2>/dev/null | tail -n +$((KEEP_LOCAL_DUMPS+1)) | xargs -r rm -f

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
wp search-replace "${SANITIZED_URL}" "${LOCAL_URL}" --all-tables --skip-columns=guid

echo "==> Applying local-only tweaks (deactivating heavy/unsafe plugins) ..."
wp plugin deactivate w3-total-cache wp-rocket wordfence jetpack --skip-plugins --skip-themes || true
wp option update blog_public 0

echo "==> Local refresh complete. Visit: ${LOCAL_URL}"
