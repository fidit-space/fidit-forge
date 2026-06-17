# Disaster Recovery & Version Control Strategy

**Date:** 2026-06-17
**Status:** Active

## Overview
To ensure complete disaster recovery capabilities and maintain a global master repository for the entire Local Lab and AI Memory vault, we have established a centralized Git repository structure. 

This guarantees that if the local machine fails, the entire environment (PMO systems, boilerplates, and knowledge base) can be rebuilt from scratch without missing a single piece of information.

## Repository Details
- **Remote Repo:** `https://github.com/umairmsm/agy-master-vault`
- **Visibility:** Private
- **Local Root:** `/media/umair/DataDrive/AGY`
- **Exclusions:** Large binaries (e.g., `Obsidian.AppImage`) and local `.env` variables are excluded via `.gitignore` to keep the vault performant.

## Branching Strategy

We use a Hub-and-Spoke branching model designed specifically to segregate global lab architecture from project-specific work.

### 1. The `master` Branch (Global Master Foundation)
- **Purpose:** Acts as the single source of truth for the **Local Lab build** and global memory.
- **Contents:**
  - `ubuntu_support`
  - Global `Memory` vault (including `00_Inbox`, `20_Operations`, `30_Engineering`, `40_Logs_and_Audits`, `90_Templates`).
  - Base `WP_Boilerplate` and universal architectures.
- **Rule:** Only merge changes here if they affect the entire local lab or the master templates.

### 2. Project Sub-Branches (e.g., `project/wp-enterprise-lab`)
- **Purpose:** Isolated workspaces for specific projects. Each project gets its own branch spawned from `master`.
- **Contents:** 
  - Everything inherited from `master`.
  - Project-specific subdirectories under `10_Projects/`.
  - Any isolated modifications to the lab infrastructure specifically required by that project.
- **Workflow:** 
  1. `git checkout master`
  2. `git pull origin master`
  3. `git checkout -b project/name-of-project`
  4. Work on the project. Commit project plans, code, and isolated memory.
  5. Push the branch to the remote repository for project-specific disaster recovery: `git push -u origin project/name-of-project`.

### 3. Disaster Recovery Execution
If the local environment is completely lost:
1. Re-install Ubuntu/OS.
2. Authenticate with GitHub (`gh auth login`).
3. Clone the vault: `git clone https://github.com/umairmsm/agy-master-vault.git /media/umair/DataDrive/AGY`.
4. Run standard update to fetch all project branches: `git fetch --all`.
5. The local lab and all memory are instantly restored. Download the `Obsidian.AppImage` again and open the vault.
