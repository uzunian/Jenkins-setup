# Jenkins Windows Agent Setup Script
# This script sets up a Jenkins agent on Windows

param(
    [string]$JenkinsUrl = "",
    [string]$AgentName = "",
    [string]$AgentSecret = "",
    [string]$WorkDir = "$env:USERPROFILE\jenkins-agent"
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Jenkins Windows Agent Setup" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check for Node.js 20.x
Write-Host "Checking for Node.js 20.x..." -ForegroundColor Yellow
$nodeVersion = $null
try {
    $nodeVersion = node --version 2>$null
    if ($nodeVersion) {
        $majorVersion = [int]($nodeVersion -replace 'v(\d+)\..*', '$1')
        if ($majorVersion -ge 20) {
            Write-Host "Node.js $nodeVersion found!" -ForegroundColor Green
        }
        else {
            Write-Host "Node.js version $nodeVersion found, but 20.x is required." -ForegroundColor Red
            $nodeVersion = $null
        }
    }
}
catch {
    $nodeVersion = $null
}

if (-not $nodeVersion) {
    Write-Host "Node.js 20.x not found. Installing..." -ForegroundColor Yellow
    
    # Check for Chocolatey
    $chocoInstalled = Get-Command choco -ErrorAction SilentlyContinue
    if ($chocoInstalled) {
        Write-Host "Installing Node.js 20.x via Chocolatey..." -ForegroundColor Yellow
        choco install nodejs-lts --version=20.11.0 -y
        refreshenv
    }
    else {
        Write-Host "Chocolatey not found. Please install Node.js 20.x manually from:" -ForegroundColor Yellow
        Write-Host "https://nodejs.org/en/download/" -ForegroundColor Cyan
        Write-Host ""
        $install = Read-Host "Press Enter after installing Node.js, or 'q' to quit"
        if ($install -eq 'q') {
            exit 1
        }
    }
    
    # Verify installation
    try {
        $nodeVersion = node --version
        Write-Host "Node.js $nodeVersion installed successfully!" -ForegroundColor Green
    }
    catch {
        Write-Host "Failed to verify Node.js installation. Please install manually." -ForegroundColor Red
        exit 1
    }
}

# Prompt for Jenkins URL if not provided
if ([string]::IsNullOrEmpty($JenkinsUrl)) {
    Write-Host ""
    Write-Host "Enter Jenkins server details:" -ForegroundColor Yellow
    $JenkinsUrl = Read-Host "Jenkins URL (e.g., http://localhost:8080)"
}

if ([string]::IsNullOrEmpty($JenkinsUrl)) {
    Write-Host "Jenkins URL is required!" -ForegroundColor Red
    exit 1
}

# Prompt for agent name if not provided
if ([string]::IsNullOrEmpty($AgentName)) {
    $AgentName = Read-Host "Agent name (e.g., windows-agent-01)"
}

if ([string]::IsNullOrEmpty($AgentName)) {
    Write-Host "Agent name is required!" -ForegroundColor Red
    exit 1
}

# Prompt for agent secret if not provided
if ([string]::IsNullOrEmpty($AgentSecret)) {
    Write-Host ""
    Write-Host "To get the agent secret:" -ForegroundColor Yellow
    Write-Host "1. Go to Jenkins -> Manage Jenkins -> Manage Nodes" -ForegroundColor Cyan
    Write-Host "2. Click 'New Node' or select existing node" -ForegroundColor Cyan
    Write-Host "3. Copy the 'Secret' from the node configuration" -ForegroundColor Cyan
    Write-Host ""
    $AgentSecret = Read-Host "Agent secret"
}

if ([string]::IsNullOrEmpty($AgentSecret)) {
    Write-Host "Agent secret is required!" -ForegroundColor Red
    exit 1
}

# Prompt for working directory if not provided
if ([string]::IsNullOrEmpty($WorkDir)) {
    $WorkDir = Read-Host "Working directory (default: $env:USERPROFILE\jenkins-agent)"
    if ([string]::IsNullOrEmpty($WorkDir)) {
        $WorkDir = "$env:USERPROFILE\jenkins-agent"
    }
}

# Create working directory
Write-Host ""
Write-Host "Creating working directory: $WorkDir" -ForegroundColor Yellow
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null

# Download Jenkins agent JAR
$agentJar = Join-Path $WorkDir "agent.jar"
$agentJarUrl = "$JenkinsUrl/jnlpJars/agent.jar"

Write-Host "Downloading Jenkins agent JAR..." -ForegroundColor Yellow
try {
    Invoke-WebRequest -Uri $agentJarUrl -OutFile $agentJar -UseBasicParsing
    Write-Host "Agent JAR downloaded successfully!" -ForegroundColor Green
}
catch {
    Write-Host "Failed to download agent JAR: $_" -ForegroundColor Red
    Write-Host "Please ensure Jenkins is running and accessible at $JenkinsUrl" -ForegroundColor Yellow
    exit 1
}

# Create run script
$runScript = Join-Path $WorkDir "run-agent.ps1"
$runScriptContent = @"
# Jenkins Agent Run Script
# Run this script to start the Jenkins agent

`$JenkinsUrl = "$JenkinsUrl"
`$AgentName = "$AgentName"
`$AgentSecret = "$AgentSecret"
`$WorkDir = "$WorkDir"
`$AgentJar = Join-Path `$WorkDir "agent.jar"

Write-Host "Starting Jenkins agent: `$AgentName" -ForegroundColor Cyan
Write-Host "Connecting to: `$JenkinsUrl" -ForegroundColor Cyan
Write-Host ""

# Set Java path if needed (adjust if Java is in different location)
`$javaPath = "java"
if (-not (Get-Command java -ErrorAction SilentlyContinue)) {
    Write-Host "Java not found in PATH. Please install Java 11 or later." -ForegroundColor Red
    Write-Host "Download from: https://adoptium.net/" -ForegroundColor Yellow
    exit 1
}

# Start agent
cd `$WorkDir
& `$javaPath -jar `$AgentJar -jnlpUrl `$JenkinsUrl/computer/`$AgentName/slave-agent.jnlp -secret `$AgentSecret -workDir `$WorkDir
"@

Set-Content -Path $runScript -Value $runScriptContent
Write-Host "Run script created: $runScript" -ForegroundColor Green

# Create desktop shortcut
Write-Host ""
Write-Host "Creating desktop shortcut..." -ForegroundColor Yellow
$desktop = [Environment]::GetFolderPath("Desktop")
$shortcutPath = Join-Path $desktop "Jenkins Agent.lnk"
$shell = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut($shortcutPath)
$shortcut.TargetPath = "powershell.exe"
$shortcut.Arguments = "-ExecutionPolicy Bypass -File `"$runScript`""
$shortcut.WorkingDirectory = $WorkDir
$shortcut.Description = "Start Jenkins Agent: $AgentName"
$shortcut.Save()
Write-Host "Desktop shortcut created!" -ForegroundColor Green

# Create configuration file
$configFile = Join-Path $WorkDir "agent-config.txt"
$configContent = @"
Jenkins URL: $JenkinsUrl
Agent Name: $AgentName
Agent Secret: $AgentSecret
Working Directory: $WorkDir
"@
Set-Content -Path $configFile -Value $configContent

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "Setup Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "Agent configuration:" -ForegroundColor Cyan
Write-Host "  Name: $AgentName" -ForegroundColor White
Write-Host "  URL: $JenkinsUrl" -ForegroundColor White
Write-Host "  Working Directory: $WorkDir" -ForegroundColor White
Write-Host ""
Write-Host "To start the agent:" -ForegroundColor Yellow
Write-Host "  1. Double-click 'Jenkins Agent' shortcut on desktop" -ForegroundColor Cyan
Write-Host "  2. Or run: $runScript" -ForegroundColor Cyan
Write-Host ""
Write-Host "Note: Make sure Java 11+ is installed before running the agent." -ForegroundColor Yellow



