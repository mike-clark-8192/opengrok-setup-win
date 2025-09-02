# Stop OpenGrok Services
# Gracefully stops Tomcat server

$ErrorActionPreference = "Stop"

Write-Host "Stopping OpenGrok Services" -ForegroundColor Cyan
Write-Host "==========================" -ForegroundColor Cyan

$tomcatDir = "C:\work\opengrok\tomcat"

# Check if Tomcat is running
Write-Host "`nChecking Tomcat status..." -ForegroundColor Yellow
$tomcatProcess = Get-Process | Where-Object { $_.ProcessName -like "*java*" -and $_.CommandLine -like "*tomcat*" }

if ($tomcatProcess) {
    Write-Host "Found Tomcat process (PID: $($tomcatProcess.Id))" -ForegroundColor Yellow
    Write-Host "Stopping Tomcat gracefully..." -ForegroundColor Yellow
    
    # Use Tomcat's shutdown script
    if (Test-Path "$tomcatDir\bin\shutdown.bat") {
        & "$tomcatDir\bin\shutdown.bat"
        
        # Wait for shutdown
        $attempts = 0
        $maxAttempts = 10
        
        while ($attempts -lt $maxAttempts) {
            Start-Sleep -Seconds 2
            $tomcatProcess = Get-Process | Where-Object { $_.ProcessName -like "*java*" -and $_.CommandLine -like "*tomcat*" }
            
            if (!$tomcatProcess) {
                Write-Host "Tomcat stopped successfully!" -ForegroundColor Green
                break
            } else {
                Write-Host "  Waiting for Tomcat to stop... ($($attempts + 1)/$maxAttempts)" -ForegroundColor Gray
                $attempts++
            }
        }
        
        # Force kill if still running
        if ($tomcatProcess) {
            Write-Host "Tomcat didn't stop gracefully. Force stopping..." -ForegroundColor Yellow
            Stop-Process -Id $tomcatProcess.Id -Force
            Start-Sleep -Seconds 2
            Write-Host "Tomcat force stopped!" -ForegroundColor Green
        }
    } else {
        Write-Host "shutdown.bat not found. Force stopping Tomcat..." -ForegroundColor Yellow
        Stop-Process -Id $tomcatProcess.Id -Force
        Write-Host "Tomcat force stopped!" -ForegroundColor Green
    }
} else {
    Write-Host "Tomcat is not running." -ForegroundColor Gray
}

# Clean up any temp files
Write-Host "`nCleaning up temporary files..." -ForegroundColor Yellow
$tempDirs = @(
    "$tomcatDir\temp\*",
    "$tomcatDir\work\Catalina\localhost\opengrok\*"
)

foreach ($tempDir in $tempDirs) {
    if (Test-Path (Split-Path $tempDir -Parent)) {
        try {
            Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
            Write-Host "  Cleaned: $(Split-Path $tempDir -Parent)" -ForegroundColor Gray
        } catch {
            # Ignore errors for locked files
        }
    }
}

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "OpenGrok services stopped!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan

Write-Host "`nTo start services again, run: .\start-opengrok.ps1" -ForegroundColor White