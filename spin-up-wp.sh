#!/bin/bash
set -e

if [ -z "$1" ]; then
  echo "❌ Error: Project name required."
  echo "Usage: ./spin-up-wp.sh my-new-client"
  exit 1
fi

PROJECT_NAME=$1
BOILERPLATE_DIR="Memory/30_Engineering/WP_Boilerplate"

if [ -d "$PROJECT_NAME" ]; then
  echo "❌ Error: Directory $PROJECT_NAME already exists!"
  exit 1
fi

echo "🚀 Bootstrapping Enterprise WordPress Lab for: $PROJECT_NAME..."

# 1. Ensure we are on master to branch off cleanly
git checkout master
git pull origin master --quiet || true

# 2. Create the new isolated project branch
git checkout -b project/$PROJECT_NAME

# 3. Scaffold the boilerplate
echo "📂 Copying Gold Standard Boilerplate..."
mkdir -p $PROJECT_NAME
cp -a $BOILERPLATE_DIR/. $PROJECT_NAME/

# 4. Inject project names dynamically
echo "⚙️  Configuring environments..."
sed -i "s/PROJECT_NAME_PLACEHOLDER/$PROJECT_NAME/g" $PROJECT_NAME/.ddev/config.yaml
sed -i "s/PROJECT_NAME_PLACEHOLDER/$PROJECT_NAME/g" $PROJECT_NAME/deploy.php
sed -i "s/PROJECT_NAME_PLACEHOLDER/$PROJECT_NAME/g" $PROJECT_NAME/composer.json || true

# 5. Generate secure .env
cd $PROJECT_NAME
cp .env.example .env

# Generate secure WP salts
for key in AUTH_KEY SECURE_AUTH_KEY LOGGED_IN_KEY NONCE_KEY AUTH_SALT SECURE_AUTH_SALT LOGGED_IN_SALT NONCE_SALT; do
    SALT=$(openssl rand -base64 48 | tr -dc 'a-zA-Z0-9' | head -c 64)
    sed -i "s/$key='generateme'/$key='$SALT'/g" .env
done

# 6. Spin up environment and install WP Core
echo "🐳 Booting DDEV Containers & Provisioning..."
ddev start
composer install --no-interaction
ddev wp core install --url="https://$PROJECT_NAME.ddev.site" --title="$PROJECT_NAME" --admin_user=admin --admin_password=admin --admin_email=dev@example.com

# 7. Commit the fresh project
cd ..
git add $PROJECT_NAME/
git commit -m "init: scaffold new enterprise wordpress lab for $PROJECT_NAME"

echo "================================================="
echo "✅ SUCCESS! Your isolated environment is online."
echo "🌐 Local Site: https://$PROJECT_NAME.ddev.site"
echo "🔐 Username: admin | Password: admin"
echo "🌿 Git Branch: project/$PROJECT_NAME"
echo "================================================="
