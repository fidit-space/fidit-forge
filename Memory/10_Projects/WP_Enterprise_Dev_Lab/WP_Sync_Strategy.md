# Research: Database & Media Synchronization Strategy

**Date:** 2026-06-16
**Role/Perspective:** Principal DevOps Engineer
**Objective:** Establish a robust workflow for syncing production databases and media to local/staging environments without overwriting local configs or exposing PII.

## 1. Database Synchronization & Scrubbing
Syncing WordPress databases is notoriously tricky due to serialized data and environment-specific URLs in the `wp_options` table.

### The Enterprise Approach: WP-CLI + Anonymization Scripts
For a world-class DDEV + Bedrock lab, the most resilient automated method uses **WP-CLI**.

1. **Dump & Pull:** A script (or DDEV custom command) SSHs into the production/staging server and runs `wp db export`.
2. **Search and Replace:** The script downloads the SQL file, imports it locally, and immediately runs `wp search-replace 'https://production.com' 'https://local.ddev.site'` to fix URLs and serialized data safely.
3. **PII Scrubbing (Crucial):** To prevent sensitive customer data (emails, passwords, WooCommerce orders) from sitting on developers' local machines, the script runs a scrubbing command (e.g., `wp user update $(wp user list --field=ID) --user_pass=password --user_email=dev@local.test`).
4. **Environment Isolation:** Bedrock handles database credentials securely via `.env`. A database pull will *never* overwrite the local DB connection strings.

*Alternative:* Use premium plugins like **WP Migrate DB Pro** via its CLI add-on, but writing custom WP-CLI scripts offers more control for PII scrubbing.

## 2. Media Synchronization (The "No Download" Rule)
Enterprise sites often have gigabytes (or terabytes) of media. Downloading this to a local environment is a massive waste of bandwidth and time.

### The Enterprise Approach: S3 Offloading or NGINX Proxy
1. **Best Practice (S3 Offloading):** Use a plugin like **WP Offload Media** to push all `wp-content/uploads` to an AWS S3 (or Google Cloud Storage) bucket. All environments (Production, Staging, Local) simply link to the same S3 bucket for media. **Zero local sync required.**
2. **Alternative (NGINX Reverse Proxy):** If S3 isn't an option, configure DDEV's NGINX to intercept 404 errors for images in the `wp-content/uploads` folder and automatically proxy the request to the live production URL. This means images load on your local site directly from production on-the-fly.

## 🏆 Final Recommendation
- **Database:** Create custom DDEV commands (`ddev pull-db`) that use WP-CLI over SSH to fetch the DB, perform search-replace, and execute a PII-scrubbing script.
- **Media:** Implement S3 Offloading so no media files ever need to be stored or synced locally.

*Documented for PMO historical tracking.*
