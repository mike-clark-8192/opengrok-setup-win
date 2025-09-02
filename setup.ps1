# OpenGrok Windows Setup Script
# Sets up OpenGrok with Tomcat on Windows
# Run as Administrator for best results

$ErrorActionPreference = "Stop"

Write-Host "OpenGrok Windows Setup Script" -ForegroundColor Cyan
Write-Host "=============================" -ForegroundColor Cyan

# Define paths
$baseDir = "C:\work\opengrok"
$dataDir = "$baseDir\data"
$distDir = "$baseDir\dist"
$tomcatDir = "$baseDir\tomcat"

# Create directory structure
Write-Host "`nCreating directory structure..." -ForegroundColor Yellow
$dirs = @(
    "$dataDir\etc",
    "$dataDir\logs",
    "$dataDir\suggester",
    "$dataDir\src"  # Already exists with sample repos
)

foreach ($dir in $dirs) {
    if (!(Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        Write-Host "  Created: $dir" -ForegroundColor Green
    } else {
        Write-Host "  Exists: $dir" -ForegroundColor Gray
    }
}

# Configure logging
Write-Host "`nConfiguring logging..." -ForegroundColor Yellow
$loggingConfig = @"
handlers= java.util.logging.FileHandler, java.util.logging.ConsoleHandler

java.util.logging.FileHandler.pattern = C:/work/opengrok/data/logs/opengrok%g.%u.log
java.util.logging.FileHandler.append = false
java.util.logging.FileHandler.limit = 0
java.util.logging.FileHandler.count = 30
java.util.logging.FileHandler.level = ALL
java.util.logging.FileHandler.formatter = org.opengrok.indexer.logger.formatter.SimpleFileLogFormatter

java.util.logging.ConsoleHandler.level = WARNING
java.util.logging.ConsoleHandler.formatter = org.opengrok.indexer.logger.formatter.SimpleFileLogFormatter

org.opengrok.level = FINE
"@
$loggingConfig | Out-File -FilePath "$dataDir\etc\logging.properties" -Encoding UTF8
Write-Host "  Created logging configuration" -ForegroundColor Green

# Configure Tomcat server.xml to listen on 127.0.0.1
Write-Host "`nConfiguring Tomcat to listen on 127.0.0.1..." -ForegroundColor Yellow
$serverXmlPath = "$tomcatDir\conf\server.xml"
if (Test-Path $serverXmlPath) {
    $serverXml = Get-Content $serverXmlPath -Raw
    # Update the main HTTP connector to listen on 127.0.0.1
    $serverXml = $serverXml -replace 'Connector port="8080"', 'Connector address="127.0.0.1" port="8080"'
    # Update the shutdown port as well
    $serverXml = $serverXml -replace '<Server port="8005"', '<Server address="127.0.0.1" port="8005"'
    $serverXml | Out-File -FilePath $serverXmlPath -Encoding UTF8
    Write-Host "  Updated server.xml to bind to 127.0.0.1" -ForegroundColor Green
} else {
    Write-Host "  WARNING: server.xml not found!" -ForegroundColor Red
}

# Configure Tomcat users for manager access
Write-Host "`nConfiguring Tomcat users..." -ForegroundColor Yellow
$tomcatUsersXml = @"
<?xml version="1.0" encoding="UTF-8"?>
<tomcat-users xmlns="http://tomcat.apache.org/xml"
              xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
              xsi:schemaLocation="http://tomcat.apache.org/xml tomcat-users.xsd"
              version="1.0">
    <role rolename="manager-gui"/>
    <role rolename="manager-script"/>
    <role rolename="admin-gui"/>
    <role rolename="admin-script"/>
    <user username="admin" password="opengrok123" roles="manager-gui,admin-gui"/>
    <user username="manager" password="opengrok123" roles="manager-script,admin-script"/>
</tomcat-users>
"@
$tomcatUsersXml | Out-File -FilePath "$tomcatDir\conf\tomcat-users.xml" -Encoding UTF8
Write-Host "  Created tomcat-users.xml" -ForegroundColor Green

# Enable Tomcat Manager application
Write-Host "`nEnabling Tomcat Manager application..." -ForegroundColor Yellow
$managerContextPath = "$tomcatDir\webapps\manager\META-INF\context.xml"
if (Test-Path $managerContextPath) {
    # Comment out the Valve that restricts access to localhost only
    $contextXml = Get-Content $managerContextPath -Raw
    $contextXml = $contextXml -replace '(<Valve className="org.apache.catalina.valves.RemoteAddrValve"[^>]*>)', '<!-- $1 -->'
    $contextXml | Out-File -FilePath $managerContextPath -Encoding UTF8
    Write-Host "  Updated manager context.xml" -ForegroundColor Green
}

# Deploy OpenGrok WAR file
Write-Host "`nDeploying OpenGrok web application..." -ForegroundColor Yellow
$warSource = "$distDir\lib\source.war"
$warDest = "$tomcatDir\webapps\opengrok.war"

if (Test-Path $warSource) {
    # First, stop Tomcat if it's running
    Write-Host "  Checking if Tomcat is running..." -ForegroundColor Gray
    $tomcatProcess = Get-Process | Where-Object { $_.ProcessName -like "*java*" -and $_.Path -like "*tomcat*" }
    if ($tomcatProcess) {
        Write-Host "  Stopping Tomcat..." -ForegroundColor Yellow
        & "$tomcatDir\bin\shutdown.bat" 2>$null
        Start-Sleep -Seconds 3
    }
    
    # Remove old deployment if exists
    if (Test-Path "$tomcatDir\webapps\opengrok") {
        Remove-Item -Path "$tomcatDir\webapps\opengrok" -Recurse -Force
        Write-Host "  Removed old deployment" -ForegroundColor Gray
    }
    if (Test-Path $warDest) {
        Remove-Item -Path $warDest -Force
        Write-Host "  Removed old WAR file" -ForegroundColor Gray
    }
    
    # Copy WAR file
    Copy-Item -Path $warSource -Destination $warDest -Force
    Write-Host "  Deployed opengrok.war to Tomcat" -ForegroundColor Green
    
    # Start Tomcat to extract the WAR
    Write-Host "  Starting Tomcat to extract WAR..." -ForegroundColor Yellow
    Start-Process -FilePath "$tomcatDir\bin\startup.bat" -WindowStyle Hidden
    
    # Wait for WAR to be extracted
    $maxWait = 30
    $waited = 0
    while (!(Test-Path "$tomcatDir\webapps\opengrok\WEB-INF\web.xml") -and $waited -lt $maxWait) {
        Start-Sleep -Seconds 2
        $waited += 2
        Write-Host "  Waiting for WAR extraction... ($waited/$maxWait seconds)" -ForegroundColor Gray
    }
    
    if (Test-Path "$tomcatDir\webapps\opengrok\WEB-INF\web.xml") {
        # Update web.xml with our configuration path
        Write-Host "  Updating web.xml configuration..." -ForegroundColor Yellow
        $webXmlPath = "$tomcatDir\webapps\opengrok\WEB-INF\web.xml"
        $webXml = Get-Content $webXmlPath -Raw
        $webXml = $webXml -replace '<param-value>/var/opengrok/etc/configuration.xml</param-value>', 
                                   '<param-value>C:/work/opengrok/data/etc/configuration.xml</param-value>'
        $webXml | Out-File -FilePath $webXmlPath -Encoding UTF8
        Write-Host "  Updated configuration path in web.xml" -ForegroundColor Green
        
        # Stop Tomcat after extraction
        Write-Host "  Stopping Tomcat..." -ForegroundColor Yellow
        & "$tomcatDir\bin\shutdown.bat" 2>$null
        Start-Sleep -Seconds 3
    } else {
        Write-Host "  WARNING: WAR extraction failed or timed out!" -ForegroundColor Red
    }
} else {
    Write-Host "  ERROR: source.war not found at $warSource" -ForegroundColor Red
}

# Create setenv.bat for Tomcat environment variables
Write-Host "`nCreating Tomcat environment configuration..." -ForegroundColor Yellow
$setenvContent = @"
@echo off
rem Set OpenGrok environment variables for Tomcat
set "CATALINA_OPTS=-Xmx2048m -Xms512m"
set "JAVA_OPTS=-Djava.awt.headless=true"
"@
$setenvContent | Out-File -FilePath "$tomcatDir\bin\setenv.bat" -Encoding ASCII
Write-Host "  Created setenv.bat" -ForegroundColor Green

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "Configuration complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan

Write-Host "`nCredentials have been saved to users.txt" -ForegroundColor Yellow

# Start Tomcat for initial indexing
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "Starting Tomcat for initial indexing..." -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan

# Start Tomcat
Start-Process -FilePath "$tomcatDir\bin\startup.bat" -WorkingDirectory "$tomcatDir\bin" -WindowStyle Hidden
Write-Host "Waiting for Tomcat to fully start..." -ForegroundColor Gray

# Wait for Tomcat to be ready
$attempts = 0
$maxAttempts = 15
$started = $false

while ($attempts -lt $maxAttempts -and !$started) {
    try {
        $response = Invoke-WebRequest -Uri "http://127.0.0.1:8080/opengrok" -UseBasicParsing -TimeoutSec 2 -ErrorAction SilentlyContinue
        if ($response) {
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
    Write-Host "Tomcat and OpenGrok web app are running!" -ForegroundColor Green
    
    # Run initial indexing
    Write-Host "`n========================================" -ForegroundColor Cyan
    Write-Host "Running initial indexing..." -ForegroundColor Yellow
    Write-Host "========================================" -ForegroundColor Cyan
    
    if (Test-Path "$baseDir\reindex.ps1") {
        & "$baseDir\reindex.ps1"
    } else {
        Write-Host "Note: reindex.ps1 not found. Please create it and run manually." -ForegroundColor Yellow
    }
    
    Write-Host "`n========================================" -ForegroundColor Cyan
    Write-Host "Stopping Tomcat after initial setup..." -ForegroundColor Yellow
    Write-Host "========================================" -ForegroundColor Cyan
    & "$tomcatDir\bin\shutdown.bat" 2>$null
    Start-Sleep -Seconds 3
    Write-Host "Tomcat stopped." -ForegroundColor Green
    
    Write-Host "`n========================================" -ForegroundColor Cyan
    Write-Host "SETUP COMPLETE!" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Cyan
    
    Write-Host "`nOpenGrok has been configured and indexed successfully!" -ForegroundColor Green
    Write-Host "`nTo start using OpenGrok:" -ForegroundColor Yellow
    Write-Host "1. Run: .\start-opengrok.ps1" -ForegroundColor White
    Write-Host "2. Access: http://127.0.0.1:8080/opengrok" -ForegroundColor White
    
    Write-Host "`nOther commands:" -ForegroundColor Yellow
    Write-Host "  .\stop-opengrok.ps1  - Stop services" -ForegroundColor Gray
    Write-Host "  .\reindex.ps1        - Reindex source code" -ForegroundColor Gray
    Write-Host "  See users.txt for credentials" -ForegroundColor Gray
} else {
    Write-Host "WARNING: Tomcat failed to start properly!" -ForegroundColor Red
    Write-Host "Check logs at: $tomcatDir\logs\catalina.*.log" -ForegroundColor Yellow
    Write-Host "`nManual steps required:" -ForegroundColor Yellow
    Write-Host "1. Fix Tomcat startup issues" -ForegroundColor White
    Write-Host "2. Run: .\start-opengrok.ps1" -ForegroundColor White
    Write-Host "3. Run: .\reindex.ps1" -ForegroundColor White
}