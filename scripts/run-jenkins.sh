#!/bin/bash
# Quick start script for Jenkins server
# This script starts Jenkins using Docker Compose

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo "========================================"
echo "Jenkins Quick Start"
echo "========================================"
echo ""

# Check for Docker
if ! command -v docker &> /dev/null; then
    echo -e "${RED}Docker is not installed!${NC}"
    echo -e "${YELLOW}Please install Docker Desktop from: https://www.docker.com/products/docker-desktop${NC}"
    exit 1
fi

# Check for Docker Compose
if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
    echo -e "${RED}Docker Compose is not installed!${NC}"
    exit 1
fi

# Determine docker-compose command
if command -v docker-compose &> /dev/null; then
    DOCKER_COMPOSE="docker-compose"
else
    DOCKER_COMPOSE="docker compose"
fi

# Get script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Change to project directory
cd "$PROJECT_DIR"

echo -e "${YELLOW}Starting Jenkins server...${NC}"
echo ""

# Start Jenkins
$DOCKER_COMPOSE up -d

# Wait for Jenkins to be ready
echo ""
echo -e "${YELLOW}Waiting for Jenkins to start...${NC}"
sleep 5

MAX_WAIT=60
WAIT_COUNT=0
while [ $WAIT_COUNT -lt $MAX_WAIT ]; do
    # Check if Jenkins is responding (200 OK or 403 Forbidden both mean it's ready)
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8080 2>/dev/null || echo "000")
    if [ "$HTTP_CODE" = "200" ] || [ "$HTTP_CODE" = "403" ]; then
        echo -e "${GREEN}Jenkins is ready!${NC}"
        break
    fi
    echo -n "."
    sleep 2
    WAIT_COUNT=$((WAIT_COUNT + 2))
done

if [ $WAIT_COUNT -ge $MAX_WAIT ]; then
    echo ""
    echo -e "${RED}Jenkins failed to start within $MAX_WAIT seconds${NC}"
    echo -e "${YELLOW}Check logs with: $DOCKER_COMPOSE logs jenkins${NC}"
    exit 1
fi

# Get initial admin password
echo ""
echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}Jenkins Initial Setup${NC}"
echo -e "${CYAN}========================================${NC}"
echo ""

# Try to get password from container
PASSWORD=""
if [ -f "jenkins_home/secrets/initialAdminPassword" ]; then
    PASSWORD=$(cat jenkins_home/secrets/initialAdminPassword)
elif docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword 2>/dev/null; then
    PASSWORD=$(docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword 2>/dev/null)
fi

if [ -n "$PASSWORD" ]; then
    echo -e "${YELLOW}Initial Admin Password:${NC}"
    echo -e "${GREEN}$PASSWORD${NC}"
    echo ""
    echo -e "${YELLOW}Save this password! You'll need it to unlock Jenkins.${NC}"
else
    echo -e "${YELLOW}To get the initial admin password, run:${NC}"
    echo -e "${CYAN}docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword${NC}"
fi

echo ""
echo -e "${GREEN}Jenkins is running at: http://localhost:8080${NC}"
echo ""

# Try to open browser (macOS)
if [[ "$OSTYPE" == "darwin"* ]]; then
    echo -e "${YELLOW}Opening Jenkins in browser...${NC}"
    open http://localhost:8080
# Try to open browser (Linux)
elif command -v xdg-open &> /dev/null; then
    echo -e "${YELLOW}Opening Jenkins in browser...${NC}"
    xdg-open http://localhost:8080
fi

echo ""
echo -e "${CYAN}Useful commands:${NC}"
echo -e "  Stop Jenkins:    $DOCKER_COMPOSE down"
echo -e "  View logs:       $DOCKER_COMPOSE logs -f jenkins"
echo -e "  Restart:         $DOCKER_COMPOSE restart jenkins"
echo ""


