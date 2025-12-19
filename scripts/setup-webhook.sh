#!/bin/bash
# GitHub Webhook Setup Helper Script
# This script helps configure GitHub webhooks for Jenkins

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo "========================================"
echo "GitHub Webhook Setup for Jenkins"
echo "========================================"
echo ""

# Prompt for GitHub repository
read -p "GitHub repository (e.g., username/repo-name): " GITHUB_REPO

if [ -z "$GITHUB_REPO" ]; then
    echo -e "${RED}Repository name is required!${NC}"
    exit 1
fi

# Prompt for Jenkins URL
read -p "Jenkins URL (e.g., http://your-jenkins.com:8080): " JENKINS_URL

if [ -z "$JENKINS_URL" ]; then
    echo -e "${RED}Jenkins URL is required!${NC}"
    exit 1
fi

# Prompt for GitHub token
echo ""
echo -e "${YELLOW}You need a GitHub Personal Access Token with 'repo' and 'admin:repo_hook' permissions.${NC}"
echo -e "${CYAN}Create one at: https://github.com/settings/tokens${NC}"
echo ""
read -p "GitHub Personal Access Token: " GITHUB_TOKEN

if [ -z "$GITHUB_TOKEN" ]; then
    echo -e "${RED}GitHub token is required!${NC}"
    exit 1
fi

# Construct webhook URL
WEBHOOK_URL="$JENKINS_URL/github-webhook/"

echo ""
echo -e "${YELLOW}Setting up webhook...${NC}"
echo -e "${CYAN}Repository: $GITHUB_REPO${NC}"
echo -e "${CYAN}Webhook URL: $WEBHOOK_URL${NC}"
echo ""

# Create webhook using GitHub API
WEBHOOK_RESPONSE=$(curl -s -X POST \
  -H "Authorization: token $GITHUB_TOKEN" \
  -H "Accept: application/vnd.github.v3+json" \
  "https://api.github.com/repos/$GITHUB_REPO/hooks" \
  -d "{
    \"name\": \"web\",
    \"active\": true,
    \"events\": [\"push\", \"pull_request\"],
    \"config\": {
      \"url\": \"$WEBHOOK_URL\",
      \"content_type\": \"json\",
      \"insecure_ssl\": \"0\"
    }
  }")

# Check if webhook was created successfully
if echo "$WEBHOOK_RESPONSE" | grep -q '"id"'; then
    WEBHOOK_ID=$(echo "$WEBHOOK_RESPONSE" | grep -o '"id":[0-9]*' | grep -o '[0-9]*')
    echo -e "${GREEN}Webhook created successfully!${NC}"
    echo -e "${GREEN}Webhook ID: $WEBHOOK_ID${NC}"
else
    echo -e "${YELLOW}Webhook might already exist or there was an error.${NC}"
    echo -e "${CYAN}Response: $WEBHOOK_RESPONSE${NC}"
    echo ""
    echo -e "${YELLOW}You can also set up the webhook manually:${NC}"
    echo -e "${CYAN}1. Go to: https://github.com/$GITHUB_REPO/settings/hooks${NC}"
    echo -e "${CYAN}2. Click 'Add webhook'${NC}"
    echo -e "${CYAN}3. Payload URL: $WEBHOOK_URL${NC}"
    echo -e "${CYAN}4. Content type: application/json${NC}"
    echo -e "${CYAN}5. Events: Just the push event and Pull requests${NC}"
    echo -e "${CYAN}6. Click 'Add webhook'${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Webhook Setup Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${CYAN}Next steps:${NC}"
echo -e "1. Make sure Jenkins GitHub plugin is installed and configured"
echo -e "2. Configure your Jenkins job to use GitHub webhook trigger"
echo -e "3. Test by pushing a commit to your repository"
echo ""
echo -e "${YELLOW}To test the webhook:${NC}"
echo -e "${CYAN}curl -X POST -H 'Content-Type: application/json' \\"
echo -e "  -d '{\"ref\":\"refs/heads/main\"}' \\"
echo -e "  $WEBHOOK_URL"
echo ""



