# Architectural Research: Enterprise WordPress Local Dev

**Date:** 2026-06-16
**Role/Perspective:** Principal DevOps Engineer
**Objective:** Compare Roots Bedrock/Trellis, DDEV, and Lando for a stateless, containerized, Composer-driven WordPress environment that seamlessly integrates with CI/CD.

## 1. Roots Bedrock + Trellis
*The "Infrastructure-as-Code" Purist Approach*

- **How it works:** Bedrock transforms WordPress into a modern PHP application (12-factor app) using Composer to manage WP Core, plugins, and themes. Trellis uses Ansible to provision the servers (Local, Staging, Production).
- **Containerization:** Historically Vagrant-based, but now supports Docker via Trellis-CLI.
- **Statelessness:** Excellent. Bedrock forces configuration via `.env` files and keeps the `wp-content` clean.
- **CI/CD Transition:** **Flawless (if you manage your own servers).** Because Trellis uses the exact same Ansible playbooks to provision your local Docker container and your production Ubuntu server, environmental parity is 100%. Deployment is baked in (`trellis deploy production`).
- **Verdict:** The absolute best if you are hosting on raw cloud infrastructure (AWS EC2, DigitalOcean). It is overkill if you use managed hosting (Kinsta, WP Engine).

## 2. DDEV
*The "Developer Experience (DX)" Champion*

- **How it works:** An open-source, Go-based Docker wrapper designed specifically for PHP CMSs. 
- **Containerization:** 100% Docker under the hood. Extremely fast and lightweight.
- **Statelessness:** Supports Bedrock natively. You can use DDEV to spin up the containers, while using Bedrock's Composer structure for the code.
- **CI/CD Transition:** **Highly Flexible.** DDEV doesn't try to manage your production server. Instead, it gives you a perfect local environment. You then use GitHub Actions or GitLab CI to build the Composer dependencies and push the artifact to your hosting provider.
- **Verdict:** The industry standard for local WordPress development right now. It integrates out-of-the-box with platform providers like Pantheon, Platform.sh, and Acquia.

## 3. Lando
*The "Kitchen Sink" Orchestrator*

- **How it works:** Similar to DDEV, a Docker-compose wrapper that uses a `.lando.yml` file to define "recipes".
- **Containerization:** 100% Docker.
- **Statelessness:** Supports Bedrock/Composer setups well. 
- **CI/CD Transition:** Strong, but can be sluggish. Lando is incredibly powerful if your WP site requires complex microservices (e.g., Elasticsearch, Redis, custom Node.js APIs) because adding them is just one line of YAML. However, it tends to be slower and heavier on CPU than DDEV.
- **Verdict:** Great for highly complex, multi-service architectures, but generally losing ground to DDEV for standard WP setups due to performance overhead.

---

## 🏆 Final Recommendation for the World-Class Lab

To achieve a **Stateless, Containerized, and CI/CD-Ready** architecture, the winning combination is:

**DDEV + Roots Bedrock**

1. **Why Bedrock?** It solves the "Stateless & Composer" requirement. You will never commit a plugin to Git again. You commit `composer.json`, and the CI/CD pipeline builds the vendor folder.
2. **Why DDEV?** It solves the "Containerized & Fast" requirement. It runs Bedrock flawlessly, is significantly faster than Lando, and decouples local dev from production, meaning you can deploy your Bedrock app anywhere using standard GitHub Actions.

*Documented for PMO historical tracking.*
