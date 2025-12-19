# Quick start script for Jenkins server (Windows)
# This script starts Jenkins using Docker Compose

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Jenkins Quick Start" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check for Docker
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "Docker is not installed!" -ForegroundColor Red
    Write-Host "Please install Docker Desktop from: https://www.docker.com/products/docker-desktop" -ForegroundColor Yellow
    exit 1
}

# Check for Docker Compose
$dockerComposeCmd = $null
if (Get-Command docker-compose -ErrorAction SilentlyContinue) {
    $dockerComposeCmd = "docker-compose"
}
elseif (docker compose version 2>$null) {
    $dockerComposeCmd = "docker compose"
}
else {
    Write-Host "Docker Compose is not installed!" -ForegroundColor Red
    exit 1
}

# Get script directory
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectDir = Split-Path -Parent $scriptDir

# Change to project directory
Set-Location $projectDir

Write-Host "Starting Jenkins server..." -ForegroundColor Yellow
Write-Host ""

# Start Jenkins
& $dockerComposeCmd up -d

# Wait for Jenkins to be ready
Write-Host ""
Write-Host "Waiting for Jenkins to start..." -ForegroundColor Yellow
Start-Sleep -Seconds 5

$maxWait = 60
$waitCount = 0
$jenkinsReady = $false
$logPath = Join-Path $projectDir ".cursor\debug.log"

# #region agent log
try {
    $logEntry = @{
        sessionId    = "debug-session"
        runId        = "run1"
        hypothesisId = "A"
        location     = "run-jenkins.ps1:43"
        message      = "Starting Jenkins health check loop"
        data         = @{
            maxWait     = $maxWait
            initialWait = 5
        }
        timestamp    = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
    } | ConvertTo-Json -Compress
    Add-Content -Path $logPath -Value $logEntry -ErrorAction SilentlyContinue
}
catch {}
# #endregion

while ($waitCount -lt $maxWait) {
    try {
        # #region agent log
        try {
            $logEntry = @{
                sessionId    = "debug-session"
                runId        = "run1"
                hypothesisId = "A,B,C"
                location     = "run-jenkins.ps1:51"
                message      = "Attempting health check"
                data         = @{
                    waitCount  = $waitCount
                    uri        = "http://localhost:8080"
                    timeoutSec = 5
                }
                timestamp    = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
            } | ConvertTo-Json -Compress
            Add-Content -Path $logPath -Value $logEntry -ErrorAction SilentlyContinue
        }
        catch {}
        # #endregion
        
        # Use try-catch to handle HTTP errors, but check status code explicitly
        # Jenkins returns 403 during initial setup, which means it's ready
        $response = $null
        $statusCode = $null
        
        try {
            $response = Invoke-WebRequest -Uri "http://localhost:8080" -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
            $statusCode = $response.StatusCode
        }
        catch {
            # Check if we got an HTTP error response (like 403)
            if ($_.Exception.Response) {
                $statusCode = [int]$_.Exception.Response.StatusCode
                # #region agent log
                try {
                    $logEntry = @{
                        sessionId    = "debug-session"
                        runId        = "run1"
                        hypothesisId = "A"
                        location     = "run-jenkins.ps1:65"
                        message      = "Got HTTP error response"
                        data         = @{
                            statusCode = $statusCode
                            waitCount  = $waitCount
                        }
                        timestamp    = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
                    } | ConvertTo-Json -Compress
                    Add-Content -Path $logPath -Value $logEntry -ErrorAction SilentlyContinue
                }
                catch {}
                # #endregion
            }
            else {
                # Connection error or timeout - Jenkins not ready yet
                # #region agent log
                try {
                    $logEntry = @{
                        sessionId    = "debug-session"
                        runId        = "run1"
                        hypothesisId = "B,C"
                        location     = "run-jenkins.ps1:75"
                        message      = "Connection error or timeout"
                        data         = @{
                            waitCount = $waitCount
                            error     = $_.Exception.Message
                        }
                        timestamp    = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
                    } | ConvertTo-Json -Compress
                    Add-Content -Path $logPath -Value $logEntry -ErrorAction SilentlyContinue
                }
                catch {}
                # #endregion
                Write-Host "." -NoNewline
                Start-Sleep -Seconds 2
                $waitCount += 2
                continue
            }
        }
        
        # Jenkins is ready if we get 200 (OK) or 403 (Forbidden - setup page)
        if ($statusCode -eq 200 -or $statusCode -eq 403) {
            # #region agent log
            try {
                $logEntry = @{
                    sessionId    = "debug-session"
                    runId        = "run1"
                    hypothesisId = "A"
                    location     = "run-jenkins.ps1:95"
                    message      = "Health check succeeded - Jenkins ready"
                    data         = @{
                        statusCode = $statusCode
                        waitCount  = $waitCount
                    }
                    timestamp    = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
                } | ConvertTo-Json -Compress
                Add-Content -Path $logPath -Value $logEntry -ErrorAction SilentlyContinue
            }
            catch {}
            # #endregion
            
            Write-Host ""
            Write-Host "Jenkins is ready!" -ForegroundColor Green
            $jenkinsReady = $true
            break
        }
        else {
            # Unexpected status code
            # #region agent log
            try {
                $logEntry = @{
                    sessionId    = "debug-session"
                    runId        = "run1"
                    hypothesisId = "A"
                    location     = "run-jenkins.ps1:110"
                    message      = "Unexpected status code"
                    data         = @{
                        statusCode = $statusCode
                        waitCount  = $waitCount
                    }
                    timestamp    = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
                } | ConvertTo-Json -Compress
                Add-Content -Path $logPath -Value $logEntry -ErrorAction SilentlyContinue
            }
            catch {}
            # #endregion
            Write-Host "." -NoNewline
            Start-Sleep -Seconds 2
            $waitCount += 2
        }
    }
    catch {
        # #region agent log
        try {
            $errorDetails = @{
                exceptionType = $_.Exception.GetType().FullName
                message       = $_.Exception.Message
            }
            $logEntry = @{
                sessionId    = "debug-session"
                runId        = "run1"
                hypothesisId = "C"
                location     = "run-jenkins.ps1:125"
                message      = "Unexpected exception in health check"
                data         = @{
                    waitCount = $waitCount
                    error     = $errorDetails
                }
                timestamp    = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
            } | ConvertTo-Json -Compress
            Add-Content -Path $logPath -Value $logEntry -ErrorAction SilentlyContinue
        }
        catch {}
        # #endregion
        
        Write-Host "." -NoNewline
        Start-Sleep -Seconds 2
        $waitCount += 2
    }
}

if (-not $jenkinsReady) {
    Write-Host ""
    Write-Host "Jenkins failed to start within $maxWait seconds" -ForegroundColor Red
    Write-Host "Check logs with: $dockerComposeCmd logs jenkins" -ForegroundColor Yellow
    exit 1
}

# Get initial admin password
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Jenkins Initial Setup" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Try to get password from container
$password = $null
try {
    $password = docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword 2>$null
    if ($password) {
        Write-Host "Initial Admin Password:" -ForegroundColor Yellow
        Write-Host $password -ForegroundColor Green
        Write-Host ""
        Write-Host "Save this password! You'll need it to unlock Jenkins." -ForegroundColor Yellow
    }
}
catch {
    # Password file might not be accessible yet
}

if (-not $password) {
    Write-Host "To get the initial admin password, run:" -ForegroundColor Yellow
    Write-Host "docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword" -ForegroundColor Cyan
}

Write-Host ""
Write-Host "Jenkins is running at: http://localhost:8080" -ForegroundColor Green
Write-Host ""

# Try to open browser
try {
    Start-Process "http://localhost:8080"
    Write-Host "Opening Jenkins in browser..." -ForegroundColor Yellow
}
catch {
    Write-Host "Could not open browser automatically. Please navigate to http://localhost:8080" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Useful commands:" -ForegroundColor Cyan
Write-Host "  Stop Jenkins:    $dockerComposeCmd down" -ForegroundColor White
Write-Host "  View logs:       $dockerComposeCmd logs -f jenkins" -ForegroundColor White
Write-Host "  Restart:         $dockerComposeCmd restart jenkins" -ForegroundColor White
Write-Host ""


