# Start OpenGrok Services
# Starts Tomcat server with OpenGrok web application

$ErrorActionPreference = "Stop"

Write-Host "Starting OpenGrok Services" -ForegroundColor Cyan
Write-Host "==========================" -ForegroundColor Cyan

$tomcatDir = "C:\work\opengrok\tomcat"

# Check if Tomcat is already running
Write-Host "`nChecking Tomcat status..." -ForegroundColor Yellow
$tomcatProcess = Get-Process | Where-Object { $_.ProcessName -like "*java*" -and $_.CommandLine -like "*tomcat*" }

if ($tomcatProcess) {
    Write-Host "Tomcat is already running (PID: $($tomcatProcess.Id))" -ForegroundColor Green
} else {
    Write-Host "Starting Tomcat..." -ForegroundColor Yellow
    
    # Check if startup.bat exists
    if (!(Test-Path "$tomcatDir\bin\startup.bat")) {
        Write-Host "ERROR: Tomcat startup.bat not found at $tomcatDir\bin\startup.bat" -ForegroundColor Red
        exit 1
    }
    
    # Start Tomcat
    Start-Process -FilePath "$tomcatDir\bin\startup.bat" -WorkingDirectory "$tomcatDir\bin" -WindowStyle Hidden
    
    Write-Host "Waiting for Tomcat to start..." -ForegroundColor Gray
    Start-Sleep -Seconds 5
    
    # Verify Tomcat started
    $attempts = 0
    $maxAttempts = 15
    $started = $false
    
    while ($attempts -lt $maxAttempts -and !$started) {
        try {
            $response = Invoke-WebRequest -Uri "http://127.0.0.1:8080" -UseBasicParsing -TimeoutSec 2 -ErrorAction SilentlyContinue
            if ($response.StatusCode -eq 200) {
                $started = $true
            }
        } catch {
            # Still starting up
        }
        
        if (!$started) {
            Write-Host "  Waiting... ($($attempts + 1)/$maxAttempts)" -ForegroundColor Gray
            Start-Sleep -Seconds 2
            $attempts++
        }
    }
    
    if ($started) {
        Write-Host "Tomcat started successfully!" -ForegroundColor Green
    } else {
        Write-Host "WARNING: Tomcat may not have started properly. Check logs at:" -ForegroundColor Yellow
        Write-Host "  $tomcatDir\logs\catalina.*.log" -ForegroundColor Gray
    }
}

# Display access information
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "OpenGrok Services Status" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan

Write-Host "`nAccess URLs:" -ForegroundColor Yellow
Write-Host "  OpenGrok:       " -NoNewline -ForegroundColor White
Write-Host "http://127.0.0.1:8080/opengrok" -ForegroundColor Cyan

Write-Host "  Tomcat Manager: " -NoNewline -ForegroundColor White
Write-Host "http://127.0.0.1:8080/manager" -ForegroundColor Cyan

Write-Host "`nCredentials:" -ForegroundColor Yellow
Write-Host "  Admin:   admin / opengrok123" -ForegroundColor Gray
Write-Host "  Manager: manager / opengrok123" -ForegroundColor Gray

Write-Host "`nLogs Location:" -ForegroundColor Yellow
Write-Host "  Tomcat:   $tomcatDir\logs\" -ForegroundColor Gray
Write-Host "  OpenGrok: C:\work\opengrok\data\logs\" -ForegroundColor Gray

Write-Host "`nTo stop services, run: .\stop-opengrok.ps1" -ForegroundColor White
Write-Host "To reindex code, run: .\reindex.ps1" -ForegroundColor White

# Test OpenGrok availability
Write-Host "`nTesting OpenGrok availability..." -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "http://127.0.0.1:8080/opengrok" -UseBasicParsing -TimeoutSec 5 -ErrorAction SilentlyContinue
    if ($response.StatusCode -eq 200) {
        Write-Host "OpenGrok is accessible!" -ForegroundColor Green
    } else {
        Write-Host "OpenGrok returned status code: $($response.StatusCode)" -ForegroundColor Yellow
    }
} catch {
    Write-Host "OpenGrok is not yet accessible. It may need initial indexing." -ForegroundColor Yellow
    Write-Host "Run .\reindex.ps1 to create the index." -ForegroundColor White
}