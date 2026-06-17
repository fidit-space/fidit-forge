#!/usr/bin/env bash
#
# sanitize-prod-db.sh
# Run this on a production-side host (CI runner or bastion) against a CLONE/READ-REPLICA
# WARNING: Never point this at the primary production DB.

set -euo pipefail

WP_PATH="/var/www/html"
DB_HOST="127.0.0.1"
DB_PORT="3306"
DB_NAME="wp_clone"
DB_USER="wp_clone_user"
DB_PASS="CHANGE_ME"
PROD_URL="https://www.example.com"
SANITIZED_URL="https://example.sanitized"

OUTPUT_DIR="/data/wp-sanitized-dumps"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
OUTPUT_FILE="${OUTPUT_DIR}/prod_sanitized_${TIMESTAMP}.sql"
OUTPUT_FILE_GZ="${OUTPUT_FILE}.gz"

ANON_IMAGE="williarin/wordpress-anonymizer:latest"

echo "==> Creating output directory if missing: ${OUTPUT_DIR}"
mkdir -p "${OUTPUT_DIR}"

echo "==> Backing up clone DB BEFORE anonymization (safety snapshot)"
cd "${WP_PATH}"
wp db export "${OUTPUT_DIR}/pre_anon_backup_${TIMESTAMP}.sql" --allow-root

echo "==> Running wordpress-anonymizer Docker against CLONE DB (IN-PLACE) ..."
DATABASE_URL="mysql://${DB_USER}:${DB_PASS}@${DB_HOST}:${DB_PORT}/${DB_NAME}?serverVersion=8.0&charset=utf8mb4"

docker run --rm \
  -e "DATABASE_URL=${DATABASE_URL}" \
  "${ANON_IMAGE}"

echo "==> Anonymization complete on CLONE DB. Exporting sanitized dump ..."
wp search-replace "${PROD_URL}" "${SANITIZED_URL}" --all-tables --skip-columns=guid --allow-root --quiet
wp db export "${OUTPUT_FILE}" --allow-root

echo "==> Compressing sanitized dump ..."
gzip -f "${OUTPUT_FILE}"

echo "==> Done. Sanitized dump at: ${OUTPUT_FILE_GZ}"
