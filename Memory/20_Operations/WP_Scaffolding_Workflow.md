# Enterprise WordPress Lab: Architecture & Workflow Guide

This document explains the exact mechanics of the AGY Global Vault, how the WordPress automation works, and how the "Second Brain" memory flows seamlessly with the codebase.

---

## 1. The Global Vault Structure (AGY)
At the root of your hard drive (`/media/umair/DataDrive/AGY`), you have a single Git repository. This is your "Monorepo."

*   **`Memory/`**: This is your Obsidian Vault. It contains **only** pure knowledge—Markdown files, project plans, meeting notes, and research. We intentionally keep heavy application code out of here so Obsidian stays lightning fast.
*   **`spin-up-wp.sh`**: The master automation script that lives at the root.

---

## 2. The Automation Flow: What happens when you request a new build?
When you type `./spin-up-wp.sh new-client` in your terminal, here is the exact step-by-step lifecycle of what the script executes:

1.  **Branch Isolation**: It checks out your `master` branch (to ensure a clean slate) and immediately creates a new isolated branch called `project/new-client`.
2.  **Scaffolding**: It copies the "Gold Standard Boilerplate" (stored safely in `Memory/30_Engineering/WP_Boilerplate`) into a brand new folder at the root of AGY called `new-client/`.
3.  **Dynamic Configuration**: It searches the boilerplate for placeholder names and injects the name `new-client` into the DDEV environment file and the `deploy.php` CI/CD file.
4.  **Security Hardening**: It creates a `.env` file, hooks it up to the isolated database, and uses OpenSSL to generate randomized, highly secure cryptographic salts for WordPress.
5.  **Provisioning**: It boots up the Docker containers (`ddev start`), downloads WordPress core via Composer, and installs the database.
6.  **Version Control Snapshot**: It automatically commits this fresh, working environment to your Git branch.

*Result: In 10 seconds, you have a working, secure, containerized WordPress site available at `https://new-client.ddev.site`.*

---

## 3. The Project Folder Structure (`new-client/`)
Once the script finishes, if you look inside the newly created `new-client/` folder, you will see the Roots Bedrock architecture:

*   **`.ddev/`**: Contains the Docker configurations. It includes our custom `commands/web/pull-db` script which you can run anytime to securely pull the live database.
*   **`config/`**: Replaces the traditional `wp-config.php`. It splits configurations by environment (development, staging, production).
*   **`web/`**: This is the actual public root of the website.
    *   **`web/wp/`**: Contains the core WordPress files. *(Note: This folder is ignored by Git because Composer downloads WP Core dynamically. You never edit files here).*
    *   **`web/app/`**: This replaces the traditional `wp-content` folder. This is where your custom themes (`web/app/themes/`) and custom plugins go.
*   **`composer.json`**: Acts as the master list of all third-party plugins and WordPress core versions.
*   **`deploy.php`**: The PHP Deployer script that handles pushing your code to the staging server with zero downtime.

---

## 4. The "Memory Flow" (Obsidian Integration)
Because we are combining a massive engineering lab with a Personal Knowledge Management (PKM) vault, we have strict rules on how "Memory" flows:

1.  **The Separation Rule**: The actual codebase (`new-client/`) lives at the root of `AGY/` (outside of the `Memory/` folder). If we put node_modules or WordPress core inside Obsidian, Obsidian would try to index 50,000 files and crash.
2.  **The PMO Bridge**: Whenever you spin up a new project, you simply create a new folder in Obsidian: `Memory/10_Projects/new-client/`. All of your meeting notes, server credentials, and architecture diagrams for that client live here.
3.  **The Symlink**: If you want your code editor (like VS Code) to easily see the Obsidian notes while you code, you can create a symlink inside the codebase that points to the Obsidian folder.

**Summary:** The code stays isolated in its own branch and folder, while the *knowledge and history* regarding that code stays permanently synced to your Obsidian `Memory/` vault on the master branch.
