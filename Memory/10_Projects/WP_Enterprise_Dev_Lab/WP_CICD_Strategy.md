# Research: Version Control & CI/CD Strategy

**Date:** 2026-06-16
**Role/Perspective:** Principal DevOps Engineer
**Objective:** Define a secure, stateless Git strategy and a zero-downtime CI/CD deployment pipeline for an enterprise WordPress architecture.

## 1. Version Control (Git Strategy)
In a traditional WordPress setup, everything (plugins, core, media) is committed to Git. In a world-class Bedrock setup, Git is strictly for *configuration and custom code*.

### What gets COMMITTED:
- `composer.json` & `composer.lock` (Defines exact versions of WP Core and third-party plugins).
- `web/app/themes/your-custom-theme/` (Your bespoke code).
- `web/app/plugins/your-custom-plugin/` (Internal company plugins).
- `.env.example` (Template for environment variables).
- `.ddev/` (Local environment configuration, so the whole team has the same local server).

### What gets IGNORED (.gitignore):
- `wp/` (WordPress Core is downloaded dynamically by Composer).
- `vendor/` (PHP libraries).
- `web/app/plugins/*` (Except custom ones, third-party plugins are downloaded by Composer).
- `web/app/uploads/` (Media is handled by S3 or ignored locally).
- `.env` (Contains production database passwords and salts—NEVER commit this).

## 2. CI/CD Deployment Strategy (Zero-Downtime)
A push to the `main` branch should trigger an automated GitHub Action (or GitLab CI) pipeline.

### The CI/CD Pipeline Flow:
1. **Build Phase:**
   - The CI runner checks out the code.
   - Runs `composer install --no-dev --optimize-autoloader` to download WP Core and plugins.
   - Navigates to the custom theme and runs `npm install && npm run build` to compile CSS/JS assets.
2. **Test Phase:**
   - Runs PHPUnit tests or code linters.
3. **Deploy Phase (Atomic Deployment):**
   - We do not simply FTP files to the live server (which causes downtime and partial loads).
   - We use an atomic deployment tool like **Deployer (PHP)** or **Envoy**.
   - The CI pipeline uploads the built artifact via SSH/Rsync to a timestamped directory on the server (e.g., `/releases/20260616120000`).
   - Once the upload is 100% complete, the server flips a symlink `/current` to point to the new timestamped folder.
   - **Result:** Zero-downtime deployments. If something breaks, rolling back is just changing the symlink back to the previous folder.

## 🏆 Final Recommendation
- **Git Flow:** Follow standard GitHub flow (feature branches -> PR -> main). Ensure `.gitignore` is strictly enforced to keep the repo lightweight.
- **Deployment:** Implement GitHub Actions with an Atomic Symlink deployment strategy (using a tool like PHP Deployer) to ensure absolute stability in production.

*Documented for PMO historical tracking.*
