<img src="https://r2cdn.perplexity.ai/pplx-full-logo-primary-dark%402x.png" style="height:64px;margin-right:32px"/>

# yes go head

Here are concrete, reusable building blocks: repo layout, `.gitignore`, `docker-compose.yml` for your local lab, and a GitHub Actions CI/CD pipeline that does rsync + atomic “release directory + symlink” deploys with no downtime.[^1][^2][^3][^4][^5]

***

## 1. Recommended repo layout

Treat this repo as “application code only” – no WordPress core, no uploads, no secrets.[^4][^6]

```text
project-root/
  wp-content/
    themes/
      your-enterprise-theme/
        assets/          # source JS/CSS
        src/             # PHP
        dist/            # built assets (CI output)
    plugins/
      your-custom-plugin/
    mu-plugins/
      company-mu-loader.php
  config/
    nginx/
      default.conf
    php/
      uploads.ini
  docker/
    Dockerfile          # for wp-php (optional, can use official image)
  .github/
    workflows/
      deploy.yml        # CI/CD pipeline
  composer.json
  composer.lock
  package.json
  vite.config.js / webpack.config.js
  .gitignore
  README.md
```

- On the server, this repo will be checked out into a `releases/<timestamp>` directory, and the web root points at a `current` symlink for zero‑downtime switches.[^7][^8]
- WordPress core is installed by the host or via Composer outside this repo; we only own `wp-content` and tooling.[^6][^9]

***

## 2. Enterprise WordPress `.gitignore`

This keeps core, uploads, runtime data, and heavy vendor folders out of Git while following patterns seen in common WP gitignore templates and WooCommerce’s version‑control recommendations.[^9][^10][^4][^6]

```gitignore
# OS / IDE noise
.DS_Store
Thumbs.db
*.swp
*.swo
.idea/
.vscode/
*.log

# Git / deploy
.git/
.gitignore
.deploy/
*.sql
*.tar.gz
*.zip

# WordPress core (if not tracked via Composer)
wp-admin/
wp-includes/
license.txt
readme.html
wp-*.php

# Runtime content
wp-content/uploads/
wp-content/cache/
wp-content/upgrade/
wp-content/backups/
wp-content/advanced-cache.php
wp-content/object-cache.php
wp-content/debug.log

# Third-party or auto-generated plugins/themes you do NOT manage in Git
wp-content/plugins/akismet/
wp-content/themes/twenty*/

# Dependencies (built in CI, not committed)
vendor/
node_modules/
npm-debug.log*
yarn.lock
pnpm-lock.yaml

# Build output
*.map
*.css.map
*.js.map
wp-content/themes/*/dist/
wp-content/plugins/*/dist/

# Local config & secrets
wp-config.php
wp-config-local.php
.env
.env.*
*.local.php

# Misc
.sass-cache
.cache/
coverage/
```

If you use Bedrock‑style WP via Composer, you would track core as a dependency and adjust the ignore list to match that layout.[^11][^6]

***

## 3. Docker‑based local dev lab (`docker-compose.yml`)

This gives you a Nginx + PHP‑FPM + MySQL stack similar to production, following common examples for WordPress with PHP‑FPM and Nginx.[^2][^12][^3][^5]

```yaml
version: "3.9"

services:
  nginx:
    image: nginx:1.25-alpine
    container_name: wp-nginx
    restart: unless-stopped
    ports:
      - "80:80"
    volumes:
      - ./wp-content:/var/www/html/wp-content:ro
      - ./config/nginx/default.conf:/etc/nginx/conf.d/default.conf:ro
    depends_on:
      - wordpress
    networks:
      - wp-net

  wordpress:
    image: wordpress:6-php8.3-fpm-alpine
    container_name: wp-php
    restart: unless-stopped
    environment:
      WORDPRESS_DB_HOST: db:3306
      WORDPRESS_DB_NAME: wordpress
      WORDPRESS_DB_USER: wpuser
      WORDPRESS_DB_PASSWORD: supersecret
      WORDPRESS_TABLE_PREFIX: wp_
    volumes:
      # core + wp-content live in this volume; in local we bind the project
      - .:/var/www/html
      - ./config/php/uploads.ini:/usr/local/etc/php/conf.d/uploads.ini:ro
    networks:
      - wp-net

  db:
    image: mariadb:11
    container_name: wp-db
    restart: unless-stopped
    environment:
      MYSQL_DATABASE: wordpress
      MYSQL_USER: wpuser
      MYSQL_PASSWORD: supersecret
      MYSQL_ROOT_PASSWORD: rootsecret
    volumes:
      - db-data:/var/lib/mysql
    networks:
      - wp-net

  mailhog:
    image: mailhog/mailhog
    container_name: wp-mailhog
    restart: unless-stopped
    ports:
      - "8025:8025"
    networks:
      - wp-net

volumes:
  db-data:

networks:
  wp-net:
    driver: bridge
```

- This mirrors typical docker‑compose setups used in tutorials and production‑like stacks (Nginx front, PHP‑FPM WordPress, MariaDB).[^12][^13][^3][^5]
- For stateless design, in production you’d replace local disk uploads with S3‑offload; locally you can keep uploads on disk for convenience.[^5][^14][^15]

Example `config/nginx/default.conf` to front PHP‑FPM (adapted from common nginx+wp+php‑fpm examples):[^3][^2][^12][^5]

```nginx
server {
    listen 80;
    server_name localhost;
    root /var/www/html;

    index index.php index.html index.htm;

    access_log /var/log/nginx/access.log;
    error_log  /var/log/nginx/error.log;

    location / {
        try_files $uri $uri/ /index.php?$args;
    }

    location ~ \.php$ {
        include fastcgi_params;
        fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
        fastcgi_pass wordpress:9000;
        fastcgi_index index.php;
    }

    location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg)$ {
        try_files $uri $uri/ @fallback;
        expires max;
        log_not_found off;
    }

    location @fallback {
        rewrite ^/(.*)$ /index.php?$args last;
    }
}
```


***

## 4. GitHub Actions CI/CD pipeline (rsync + atomic releases)

This workflow builds dependencies, compiles assets, then deploys only your `wp-content` and relevant files using SSH + rsync, similar to popular WordPress deploy actions/tutorials.[^16][^17][^1][^4]

Create `.github/workflows/deploy.yml`:

```yaml
name: CI/CD WordPress

on:
  push:
    branches:
      - develop
      - main

jobs:
  build-and-deploy:
    runs-on: ubuntu-latest

    env:
      RELEASES_PATH: /var/www/your-site/releases
      CURRENT_PATH: /var/www/your-site/current
      REMOTE_USER: ${{ secrets.REMOTE_USER }}
      REMOTE_HOST: ${{ secrets.REMOTE_HOST }}

    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Setup Node
        uses: actions/setup-node@v4
        with:
          node-version: "20"

      - name: Setup PHP
        uses: shivammathur/setup-php@v2
        with:
          php-version: "8.3"
          extensions: mbstring, intl, pdo_mysql
          coverage: none

      - name: Install PHP dependencies
        run: |
          composer install --no-dev --prefer-dist --optimize-autoloader

      - name: Install Node dependencies and build assets
        run: |
          npm ci
          npm run build

      - name: Prepare build directory
        run: |
          mkdir -p build
          rsync -av \
            --exclude '.git' \
            --exclude '.github' \
            --exclude 'node_modules' \
            --exclude 'vendor' \
            --exclude 'wp-content/uploads' \
            ./ build/

      - name: Add vendor to build (server should not run composer)
        run: |
          cp -R vendor build/vendor

      - name: Setup SSH
        uses: webfactory/ssh-agent@v0.9.0
        with:
          ssh-private-key: ${{ secrets.DEPLOY_SSH_KEY }}

      - name: Add host key
        run: |
          ssh-keyscan -H "$REMOTE_HOST" >> ~/.ssh/known_hosts

      - name: Rsync to new release directory
        run: |
          TIMESTAMP=$(date +'%Y%m%d%H%M%S')
          RELEASE_DIR=${RELEASES_PATH}/${TIMESTAMP}

          ssh ${REMOTE_USER}@${REMOTE_HOST} "mkdir -p ${RELEASE_DIR}"

          rsync -az \
            --delete \
            --exclude 'wp-content/uploads' \
            build/ ${REMOTE_USER}@${REMOTE_HOST}:${RELEASE_DIR}/

          echo "RELEASE_DIR=${RELEASE_DIR}" >> $GITHUB_ENV

      - name: Run post-deploy commands (optional)
        run: |
          ssh ${REMOTE_USER}@${REMOTE_HOST} "
            cd ${RELEASE_DIR} && \
            wp core update-db --allow-root || true && \
            wp cache flush --allow-root || true
          "

      - name: Switch symlink (zero-downtime)
        run: |
          ssh ${REMOTE_USER}@${REMOTE_HOST} "
            ln -sfn ${RELEASE_DIR} ${CURRENT_PATH} && \
            sudo systemctl reload php-fpm || true && \
            sudo systemctl reload nginx || true
          "

      - name: Cleanup old releases
        run: |
          ssh ${REMOTE_USER}@${REMOTE_HOST} "
            cd ${RELEASES_PATH} && \
            ls -1tr | head -n -5 | xargs -r rm -rf
          "
```

How this maps to “enterprise” behavior:

- **Build stage**: composer + npm build happen in CI, not on the server.[^18][^1][^7]
- **Selective deploy**: rsync excludes `.git`, `node_modules`, `uploads`, etc., similar to patterns in existing WP rsync examples.[^17][^4]
- **Atomic release**: new release dir is synced, then `current` symlink is atomically repointed; web server always serves `current`, giving zero‑downtime upgrades.[^8][^7]
- **Rollback**: to roll back, you just repoint `current` to an older release directory; you can automate that later with a script.[^7][^8]

You can extend this workflow:

- Limit deploy to `develop` → staging and `main` → production by branching on `${{ github.ref }}` and using different servers or paths.[^19][^4][^18]
- Add PHPUnit/WP‑CLI tests or coding standards before the deploy steps; fail early on quality issues.[^20][^4][^18]

***

## 5. How to use this as a reusable “lab template”

To turn this into your local enterprise WP dev lab across projects:

1. Put the structure + `.gitignore` + `docker-compose.yml` + `deploy.yml` into a bare “starter” repo.
2. For each new client:
    - Duplicate the repo, rename project, adjust domains and server paths.
    - Add project‑specific theme/plugin code in `wp-content`.
    - Wire CI secrets (`REMOTE_USER`, `REMOTE_HOST`, `DEPLOY_SSH_KEY`) per environment.[^1][^16][^4]
3. Onboard devs with:
    - `git clone …`, `docker-compose up -d`, then visit `http://localhost`.
    - Use WP‑CLI scripts to import a scrubbed DB dump from staging.[^4][^8]

If you tell me your preferred CI (GitLab, Bitbucket, GitHub) and typical hosting (cPanel VPS, Cloud VPS, managed WP), I can adapt the YAML and paths 1:1 to what you actually use day‑to‑day.
<span style="display:none">[^21][^22][^23][^24][^25][^26]</span>

<div align="center">⁂</div>

[^1]: https://github.com/marketplace/actions/wordpress-site-deploy-action

[^2]: https://tomescu.ca/setting-up-wordpress-php-fpm-nginx-and-letsencrypt-with-docker-compose/

[^3]: https://oneuptime.com/blog/post/2026-02-08-how-to-run-wordpress-with-docker-compose-nginx-mysql-php/view

[^4]: https://www.liquidweb.com/wordpress/development/deploy-github-actions/

[^5]: https://www.dchost.com/blog/en/wordpress-on-docker-compose-without-the-drama-nginx-mariadb-redis-persistent-volumes-auto‑backups-and-a-calm-update-flow/

[^6]: https://developer.woocommerce.com/docs/getting-started/version-control-deployment/

[^7]: https://dohost.us/index.php/2026/03/30/ci-cd-for-wordpress-modernizing-your-agencys-legacy-cms-workflow/

[^8]: https://dohost.us/index.php/2026/03/24/git-based-deployment-for-wordpress-a-step-by-step-guide/

[^9]: https://techcommunity.microsoft.com/blog/appsonazureblog/how-to-integrate-continuous-integration-and-deployment-with-wordpress-on-app-ser/4144886

[^10]: https://brudtkuhl.com/blog/wordpress-gitignore/

[^11]: https://4wp.dev/12factor/

[^12]: https://www.howtoforge.com/tutorial/dockerizing-wordpress-with-nginx-and-php-fpm/

[^13]: https://medium.com/swlh/wordpress-deployment-with-nginx-php-fpm-and-mariadb-using-docker-compose-55f59e5c1a

[^14]: https://roots.io/twelve-factor-06-processes/

[^15]: https://www.reddit.com/r/docker/comments/tj8qp2/containerize_an_existing_wordpress_site/

[^16]: https://github.com/marketplace/actions/wordpress-deployment-action

[^17]: https://note.com/azukiiro5317/n/n664e0a9220c5

[^18]: https://docs.wpvip.com/github-repository/build-and-deploy/ci-cd/

[^19]: https://www.youtube.com/watch?v=BrwdgJ0aGsA

[^20]: https://github.com/tcallsen/wordpress-gitlab-ci

[^21]: https://stackoverflow.com/questions/64518571/how-to-run-docker-wordpress-through-php-fpm-on-nginx

[^22]: https://github.com/LakshmiDevopsTech/docker-compose-wordpress-Nginx

[^23]: https://forums.docker.com/t/local-nginx-to-wordpress-php-fpm-container/124276

[^24]: https://techroads.org/building-twin-wordpress-traefik-nginx-docker/

[^25]: https://gist.github.com/md5/d9206eacb5a0ff5d6be0?permalink_comment_id=4679789

[^26]: https://www.youtube.com/watch?v=TswVrfNQZHc

