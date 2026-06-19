# Master System Changelog

> **Purpose:** This file acts as an immutable log of all actions, changes, and setups performed by the engineering team (or AI assistant). If the system breaks, look here to see what changed last or use this history to rebuild.

### [2026-06-16]
- **INIT:** Created the `AGY` root directory on `/media/umair/DataDrive/AGY`.
- **INIT:** Created the `ubuntu_support` subfolder for command-line friendly access.
- **INIT:** Created the `Memory` directory to serve as the local AI memory and knowledge base.
- **INSTALL:** Downloaded `Obsidian.AppImage` (v1.12.7) into `Memory` and made it executable to serve as the local GUI for this vault.
- **SETUP:** Initialized the PMO & Engineering directory structure inside the `Memory` vault (`00_Inbox`, `10_Projects`, `20_Operations`, `30_Engineering`, `40_Logs_and_Audits`, `90_Templates`).
- **SETUP:** Created the `000_Dashboard.md`, templates, and this `00_Master_Changelog.md`.
- **PROJECT:** Initialized Project Plan for Enterprise WordPress Development & Migration Lab in `10_Projects`.
- **RESEARCH:** Completed Phase 1 Research (Architecture, DB/Media Sync, CI/CD Strategy) and finalized blueprints in the Vault.
- **FILE OPS:** Ingested user's Perplexity research papers and structured them into `10_Projects/Perplexity_Research/`.
- **RESTRUCTURE:** Migrated all WP Lab research and plans into a dedicated `10_Projects/WP_Enterprise_Dev_Lab/` directory to ensure horizontal scalability for future projects.
- **WRAP-UP:** Concluded Day 1. Summary compiled in `agy_day1.md`.

### [2026-06-17]
- **DISASTER RECOVERY:** Initialized Git in `/media/umair/DataDrive/AGY` and created a global `.gitignore` (ignoring large binaries like `Obsidian.AppImage`).
- **DISASTER RECOVERY:** Created and pushed the private GitHub repository `agy-master-vault` to serve as the global master foundation.
- **OPERATIONS:** Drafted `Memory/20_Operations/Disaster_Recovery_Plan.md` outlining the branch-per-project strategy off of the global `master`.
- **HARDENING:** Updated `.gitignore` to block Obsidian cache files, configured Git LFS and merge strategies in `.gitattributes`, and deployed a custom pre-commit hook to block secrets and binary bloat.
- **PROJECT INIT (WP Lab):** On the `project/wp-enterprise-lab` branch, we provisioned a stateless WordPress environment using Roots Bedrock and DDEV. Symlinked `docs` to PMO vault.
- **OPERATIONS:** Engineered `ddev pull-db` custom command for SSH database sync, URL replacement, and PII anonymization.
- **OPERATIONS:** Implemented zero-sync media workflow using `humanmade/s3-uploads` to route `wp-content/uploads` directly to AWS S3.
- **CICD:** Implemented PHP Deployer (`deploy.php`) and `.github/workflows/wp-deploy.yml` for zero-downtime atomic staging deployments.
- **AUTOMATION:** Cloned the finalized Bedrock template into `Memory/30_Engineering/WP_Boilerplate` to serve as our Gold Standard.
- **AUTOMATION:** Created `spin-up-wp.sh` at the vault root. We can now instantly scaffold new isolated client environments, injecting secure salts and configurations with a single command.

### [2026-06-19]
- **OPERATIONS:** Authored `Memory/20_Operations/WP_Scaffolding_Workflow.md` to document the precise lifecycle, bridging, and folder structures of the local environment.
- **STRATEGY:** Formalized the "Multi-Stack Expansion Strategy" for non-WordPress frameworks (React, Node, Python), ensuring all new tech adheres to the strict Hub-and-Spoke and Docker containerization rules.
- **AI-HANDOFF:** Drafted standard operating procedures (SOP) and exact CLI prompts for integrating external AI agents (like Claude Code) seamlessly into the existing Git and Obsidian workflows.
