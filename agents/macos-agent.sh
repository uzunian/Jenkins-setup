#!/bin/bash
# Jenkins macOS Agent Setup Script
# This script sets up a Jenkins agent on macOS

set -e

echo "========================================"
echo "Jenkins macOS Agent Setup"
echo "========================================"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Check for Node.js 20.x
echo -e "${YELLOW}Checking for Node.js 20.x...${NC}"
NODE_VERSION=""
if command -v node &> /dev/null; then
    NODE_VERSION=$(node --version)
    MAJOR_VERSION=$(echo $NODE_VERSION | sed 's/v\([0-9]*\).*/\1/')
    if [ "$MAJOR_VERSION" -ge 20 ]; then
        echo -e "${GREEN}Node.js $NODE_VERSION found!${NC}"
    else
        echo -e "${RED}Node.js version $NODE_VERSION found, but 20.x is required.${NC}"
        NODE_VERSION=""
    fi
fi

if [ -z "$NODE_VERSION" ]; then
    echo -e "${YELLOW}Node.js 20.x not found. Installing via Homebrew...${NC}"
    
    # Check for Homebrew
    if ! command -v brew &> /dev/null; then
        echo -e "${YELLOW}Homebrew not found. Installing Homebrew...${NC}"
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    fi
    
    # Install Node.js 20.x
    echo -e "${YELLOW}Installing Node.js 20.x...${NC}"
    brew install node@20
    
    # Add to PATH if needed
    if [[ ":$PATH:" != *":/opt/homebrew/opt/node@20/bin:"* ]]; then
        echo 'export PATH="/opt/homebrew/opt/node@20/bin:$PATH"' >> ~/.zshrc
        export PATH="/opt/homebrew/opt/node@20/bin:$PATH"
    fi
    
    # Verify installation
    NODE_VERSION=$(node --version)
    echo -e "${GREEN}Node.js $NODE_VERSION installed successfully!${NC}"
fi

# Prompt for Jenkins URL
echo ""
echo -e "${YELLOW}Enter Jenkins server details:${NC}"
read -p "Jenkins URL (e.g., http://localhost:8080): " JENKINS_URL

if [ -z "$JENKINS_URL" ]; then
    echo -e "${RED}Jenkins URL is required!${NC}"
    exit 1
fi

# Prompt for agent name
read -p "Agent name (e.g., macos-agent-01): " AGENT_NAME

if [ -z "$AGENT_NAME" ]; then
    echo -e "${RED}Agent name is required!${NC}"
    exit 1
fi

# Prompt for agent secret
echo ""
echo -e "${YELLOW}To get the agent secret:${NC}"
echo -e "${CYAN}1. Go to Jenkins -> Manage Jenkins -> Manage Nodes${NC}"
echo -e "${CYAN}2. Click 'New Node' or select existing node${NC}"
echo -e "${CYAN}3. Copy the 'Secret' from the node configuration${NC}"
echo ""
read -p "Agent secret: " AGENT_SECRET

if [ -z "$AGENT_SECRET" ]; then
    echo -e "${RED}Agent secret is required!${NC}"
    exit 1
fi

# Prompt for working directory
read -p "Working directory (default: ~/jenkins-agent): " WORK_DIR
WORK_DIR=${WORK_DIR:-~/jenkins-agent}
WORK_DIR=$(eval echo "$WORK_DIR")  # Expand ~

# Create working directory
echo ""
echo -e "${YELLOW}Creating working directory: $WORK_DIR${NC}"
mkdir -p "$WORK_DIR"

# Download Jenkins agent JAR
AGENT_JAR="$WORK_DIR/agent.jar"
AGENT_JAR_URL="$JENKINS_URL/jnlpJars/agent.jar"

echo -e "${YELLOW}Downloading Jenkins agent JAR...${NC}"
if curl -f -o "$AGENT_JAR" "$AGENT_JAR_URL"; then
    echo -e "${GREEN}Agent JAR downloaded successfully!${NC}"
else
    echo -e "${RED}Failed to download agent JAR${NC}"
    echo -e "${YELLOW}Please ensure Jenkins is running and accessible at $JENKINS_URL${NC}"
    exit 1
fi

# Create run script
RUN_SCRIPT="$WORK_DIR/run-agent.sh"
cat > "$RUN_SCRIPT" << EOF
#!/bin/bash
# Jenkins Agent Run Script
# Run this script to start the Jenkins agent

JENKINS_URL="$JENKINS_URL"
AGENT_NAME="$AGENT_NAME"
AGENT_SECRET="$AGENT_SECRET"
WORK_DIR="$WORK_DIR"
AGENT_JAR="\$WORK_DIR/agent.jar"

echo -e "\${CYAN}Starting Jenkins agent: \$AGENT_NAME\${NC}"
echo -e "\${CYAN}Connecting to: \$JENKINS_URL\${NC}"
echo ""

# Check for Java
if ! command -v java &> /dev/null; then
    echo -e "\${RED}Java not found. Please install Java 11 or later.${NC}"
    echo -e "\${YELLOW}Install via Homebrew: brew install openjdk@11${NC}"
    exit 1
fi

# Start agent
cd "\$WORK_DIR"
java -jar "\$AGENT_JAR" -jnlpUrl "\$JENKINS_URL/computer/\$AGENT_NAME/slave-agent.jnlp" -secret "\$AGENT_SECRET" -workDir "\$WORK_DIR"
EOF

chmod +x "$RUN_SCRIPT"
echo -e "${GREEN}Run script created: $RUN_SCRIPT${NC}"

# Create macOS application shortcut (using Automator)
echo ""
echo -e "${YELLOW}Creating application shortcut...${NC}"
APP_NAME="Jenkins Agent"
APP_DIR="$HOME/Applications/$APP_NAME.app"
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"

# Create Info.plist
cat > "$APP_DIR/Contents/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>run-agent</string>
    <key>CFBundleIdentifier</key>
    <string>com.jenkins.agent</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
</dict>
</plist>
EOF

# Create executable
cat > "$APP_DIR/Contents/MacOS/run-agent" << EOF
#!/bin/bash
exec "$RUN_SCRIPT"
EOF

chmod +x "$APP_DIR/Contents/MacOS/run-agent"

# Create icon (optional - using default)
echo -e "${GREEN}Application shortcut created: $APP_DIR${NC}"

# Create configuration file
CONFIG_FILE="$WORK_DIR/agent-config.txt"
cat > "$CONFIG_FILE" << EOF
Jenkins URL: $JENKINS_URL
Agent Name: $AGENT_NAME
Agent Secret: $AGENT_SECRET
Working Directory: $WORK_DIR
EOF

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Setup Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${CYAN}Agent configuration:${NC}"
echo -e "  Name: $AGENT_NAME"
echo -e "  URL: $JENKINS_URL"
echo -e "  Working Directory: $WORK_DIR"
echo ""
echo -e "${YELLOW}To start the agent:${NC}"
echo -e "${CYAN}  1. Open 'Jenkins Agent' from Applications folder${NC}"
echo -e "${CYAN}  2. Or run: $RUN_SCRIPT${NC}"
echo ""
echo -e "${YELLOW}Note: Make sure Java 11+ is installed before running the agent.${NC}"
echo -e "${CYAN}Install via: brew install openjdk@11${NC}"



