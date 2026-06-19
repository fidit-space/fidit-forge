#!/bin/bash
set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ASCII Art
echo -e "${CYAN}"
cat << "EOF"
    ___   _______  __
   /   | / ____/ |/ /
  / /| |/ / __ |   / 
 / ___ / /_/ //   |  
/_/  |_\____//_/|_|  
=========================
Enterprise Monorepo Lab
=========================
EOF
echo -e "${NC}"

if [ -z "$1" ]; then
  echo -e "${RED}❌ Error: Project name required.${NC}"
  echo -e "${YELLOW}Usage: ./install.sh my-new-client${NC}"
  exit 1
fi

PROJECT_NAME=$1
BOILERPLATE_DIR="Memory/30_Engineering/WP_Boilerplate"

if [ -d "$PROJECT_NAME" ]; then
  echo -e "${RED}❌ Error: Directory $PROJECT_NAME already exists!${NC}"
  exit 1
fi

echo -e "${BLUE}🚀 Bootstrapping Enterprise WordPress Lab for: ${GREEN}$PROJECT_NAME${NC}..."

# 1. Ensure we are on master to branch off cleanly
git checkout master
git pull origin master --quiet || true

# 2. Create the new isolated project branch
git checkout -b project/$PROJECT_NAME

# 3. Scaffold the boilerplate
echo -e "${CYAN}📂 Copying Gold Standard Boilerplate...${NC}"
mkdir -p $PROJECT_NAME
cp -a $BOILERPLATE_DIR/. $PROJECT_NAME/

# 4. Inject project names dynamically
echo -e "${CYAN}⚙️  Configuring environments...${NC}"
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
echo -e "${CYAN}🐳 Booting DDEV Containers & Provisioning...${NC}"
ddev start
composer install --no-interaction
ddev wp core install --url="https://$PROJECT_NAME.ddev.site" --title="$PROJECT_NAME" --admin_user=admin --admin_password=admin --admin_email=dev@example.com

# 7. Commit the fresh project
cd ..
git add $PROJECT_NAME/
git commit -m "init: scaffold new enterprise lab for $PROJECT_NAME"

echo -e "${GREEN}=================================================${NC}"
echo -e "${GREEN}✅ SUCCESS! Your isolated environment is online.${NC}"
echo -e "${CYAN}🌐 Local Site: https://$PROJECT_NAME.ddev.site${NC}"
echo -e "${YELLOW}🔐 Username: admin | Password: admin${NC}"
echo -e "${BLUE}🌿 Git Branch: project/$PROJECT_NAME${NC}"
echo -e "${GREEN}=================================================${NC}"
