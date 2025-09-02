# OpenGrok Reindex Script
# Performs initial indexing or reindexing of source code
# Uses Python opengrok-indexer tool for better control

$ErrorActionPreference = "Stop"

Write-Host "OpenGrok Indexing Script" -ForegroundColor Cyan
Write-Host "========================" -ForegroundColor Cyan

# Configuration
$baseDir = "C:\work\opengrok"
$sourceRoot = "$baseDir\data\src"
$dataRoot = "$baseDir\data"
$configFile = "$dataRoot\etc\configuration.xml"
$loggingProps = "$dataRoot\etc\logging.properties"
$opengrokJar = "$baseDir\dist\lib\opengrok.jar"
$webAppUrl = "http://127.0.0.1:8080/opengrok"

# Check if this is initial index or reindex
$isInitialIndex = !(Test-Path $configFile)

if ($isInitialIndex) {
    Write-Host "`nPerforming INITIAL indexing..." -ForegroundColor Yellow
    Write-Host "This may take several minutes depending on code size." -ForegroundColor Gray
} else {
    Write-Host "`nPerforming REINDEXING (incremental)..." -ForegroundColor Yellow
    Write-Host "Only changed files will be processed." -ForegroundColor Gray
}

# Verify source directory has content
Write-Host "`nChecking source directory..." -ForegroundColor Yellow
$sourceFiles = Get-ChildItem -Path $sourceRoot -Recurse -File -ErrorAction SilentlyContinue | Select-Object -First 10
if ($sourceFiles.Count -eq 0) {
    Write-Host "WARNING: No source files found in $sourceRoot" -ForegroundColor Red
    Write-Host "Add repositories or source code to index." -ForegroundColor Yellow
} else {
    Write-Host "Found source files to index in:" -ForegroundColor Green
    $projects = Get-ChildItem -Path $sourceRoot -Directory | Select-Object -First 5
    foreach ($project in $projects) {
        Write-Host "  - $($project.Name)" -ForegroundColor Gray
    }
    if ((Get-ChildItem -Path $sourceRoot -Directory).Count -gt 5) {
        Write-Host "  ... and more" -ForegroundColor Gray
    }
}

# Build indexer command
Write-Host "`nPreparing indexer command..." -ForegroundColor Yellow

# Using opengrok-indexer Python tool (already on PATH)
$indexerArgs = @(
    "-J=-Djava.util.logging.config.file=$loggingProps",
    "-J=-Xmx2048m",  # Heap size for indexing
    "-a", $opengrokJar,
    "--",
    "-c", "ctags",  # ctags is on PATH
    "-s", $sourceRoot,
    "-d", $dataRoot,
    "-H",  # Generate history cache
    "-P",  # Enable projects
    "-S",  # Search for repositories
    "-G",  # Generate repository map
    "-W", $configFile,
    "-U", $webAppUrl  # Upload config to web app
)

# Add progress flag for better feedback
if (!$isInitialIndex) {
    $indexerArgs += "--progress"
}

Write-Host "Running indexer with:" -ForegroundColor Gray
Write-Host "  Source root: $sourceRoot" -ForegroundColor Gray
Write-Host "  Data root:   $dataRoot" -ForegroundColor Gray
Write-Host "  Config file: $configFile" -ForegroundColor Gray
Write-Host "  Web app URL: $webAppUrl" -ForegroundColor Gray

# Run the indexer
Write-Host "`nStarting indexer..." -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan

try {
    # Execute opengrok-indexer
    $process = Start-Process -FilePath "opengrok-indexer" `
                            -ArgumentList $indexerArgs `
                            -NoNewWindow `
                            -PassThru `
                            -Wait
    
    if ($process.ExitCode -eq 0) {
        Write-Host "`n========================================" -ForegroundColor Cyan
        Write-Host "Indexing completed successfully!" -ForegroundColor Green
        Write-Host "========================================" -ForegroundColor Cyan
        
        # Display statistics if available
        if (Test-Path $configFile) {
            $configSize = (Get-Item $configFile).Length / 1KB
            Write-Host "`nConfiguration file size: $([math]::Round($configSize, 2)) KB" -ForegroundColor Gray
        }
        
        # Check index directory
        $indexPath = "$dataRoot\index"
        if (Test-Path $indexPath) {
            $indexSize = (Get-ChildItem $indexPath -Recurse | Measure-Object -Property Length -Sum).Sum / 1MB
            $indexFiles = (Get-ChildItem $indexPath -Recurse -File).Count
            Write-Host "Index size: $([math]::Round($indexSize, 2)) MB ($indexFiles files)" -ForegroundColor Gray
        }
        
    } else {
        Write-Host "`nERROR: Indexing failed with exit code: $($process.ExitCode)" -ForegroundColor Red
        Write-Host "Check logs at: $dataRoot\logs\opengrok*.log" -ForegroundColor Yellow
    }
} catch {
    Write-Host "`nERROR: Failed to run indexer: $_" -ForegroundColor Red
    Write-Host "`nTroubleshooting:" -ForegroundColor Yellow
    Write-Host "1. Ensure opengrok-indexer is on PATH" -ForegroundColor Gray
    Write-Host "2. Ensure ctags is on PATH" -ForegroundColor Gray
    Write-Host "3. Check Java installation (requires Java 17-21)" -ForegroundColor Gray
    Write-Host "4. Check logs at: $dataRoot\logs\" -ForegroundColor Gray
}

# =============================================================================
# AUTO-INDEXING SETUP NOTES
# =============================================================================
# To set up automatic reindexing, you can use Windows Task Scheduler:
#
# 1. Open Task Scheduler (taskschd.msc)
# 2. Create a new task with these settings:
#    - Name: "OpenGrok Reindex"
#    - Trigger: Daily at 2:00 AM (or your preferred time)
#    - Action: Start a program
#      Program: powershell.exe
#      Arguments: -ExecutionPolicy Bypass -File "C:\work\opengrok\reindex.ps1"
#    - Run whether user is logged on or not
#    - Run with highest privileges
#
# Alternative: Use a scheduled task via PowerShell:
# $action = New-ScheduledTaskAction -Execute "powershell.exe" `
#           -Argument "-ExecutionPolicy Bypass -File C:\work\opengrok\reindex.ps1"
# $trigger = New-ScheduledTaskTrigger -Daily -At 2:00AM
# Register-ScheduledTask -TaskName "OpenGrok Reindex" -Action $action -Trigger $trigger
#
# For continuous monitoring (file watchers), consider using:
# - FileSystemWatcher in PowerShell for real-time updates
# - Third-party tools like Directory Monitor
# - Git hooks for post-commit indexing
# =============================================================================

Write-Host "`nNext steps:" -ForegroundColor Yellow
if ($isInitialIndex) {
    Write-Host "1. Start OpenGrok: .\start-opengrok.ps1" -ForegroundColor White
    Write-Host "2. Access web interface: http://127.0.0.1:8080/opengrok" -ForegroundColor White
} else {
    Write-Host "1. Refresh browser to see updated index" -ForegroundColor White
    Write-Host "2. Check logs if any issues: $dataRoot\logs\" -ForegroundColor White
}

Write-Host "`nTo set up auto-indexing, see comments in this script." -ForegroundColor Gray