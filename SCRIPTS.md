# OpenGrok PowerShell Scripts Guide

This guide explains how to use the PowerShell scripts for managing OpenGrok on Windows.

## 📋 Prerequisites

Before running any scripts, ensure you have:
- ✅ Java 17-21 installed and `JAVA_HOME` configured
- ✅ Universal Ctags installed and on PATH
- ✅ OpenGrok distribution extracted to `C:\work\opengrok\dist`
- ✅ Tomcat 10.1.44 installed at `C:\work\opengrok\tomcat`
- ✅ Python opengrok-tools installed and on PATH
- ✅ Source code to index in `C:\work\opengrok\data\src`

## 🚀 Quick Start (First Time Setup)

```powershell
# 1. Run the setup script (only needed once)
.\setup.ps1

# 2. Start OpenGrok for daily use
.\start-opengrok.ps1

# 3. Open your browser to:
#    http://127.0.0.1:8080/opengrok
```

## 📜 Script Descriptions

### setup.ps1 - Initial Configuration (Run Once)
**Purpose:** Configures OpenGrok, Tomcat, and performs initial indexing  
**When to run:** Only once, during initial setup

This script performs the following operations in order:
1. Creates directory structure (`data/etc`, `data/logs`, `data/suggester`)
2. Configures logging properties for Windows paths
3. Updates Tomcat to listen on 127.0.0.1 (localhost only)
4. Sets up Tomcat admin credentials
5. Deploys OpenGrok WAR file as `opengrok.war`
6. **Starts Tomcat temporarily** (required for indexing)
7. Runs initial indexing of source code
8. **Stops Tomcat** after setup completes

**Modified files:**
- `tomcat/conf/server.xml` - Adds address="127.0.0.1" bindings
- `tomcat/conf/tomcat-users.xml` - Creates admin/manager users
- `tomcat/webapps/manager/META-INF/context.xml` - Enables manager access
- `tomcat/bin/setenv.bat` - Creates JVM settings (new file)
- `tomcat/webapps/opengrok/WEB-INF/web.xml` - Updates configuration path

**Output:** Configuration files, initial index, and `users.txt` with credentials

### start-opengrok.ps1 - Start Services
**Purpose:** Starts Tomcat with OpenGrok web application  
**When to run:** Each time you want to use OpenGrok

Features:
- Checks if Tomcat is already running
- Starts Tomcat if not running
- Waits for services to be ready
- Displays access URLs and credentials
- Tests OpenGrok availability

**Expected output:**
```
Starting OpenGrok Services
==========================
Tomcat started successfully!

Access URLs:
  OpenGrok:       http://127.0.0.1:8080/opengrok
  Tomcat Manager: http://127.0.0.1:8080/manager
```

### stop-opengrok.ps1 - Stop Services
**Purpose:** Gracefully stops all OpenGrok services  
**When to run:** When you're done using OpenGrok

Features:
- Gracefully shuts down Tomcat
- Force stops if graceful shutdown fails
- Cleans up temporary files
- Safe to run even if services aren't running

### reindex.ps1 - Update Search Index
**Purpose:** Updates the search index with new or modified code  
**When to run:** After adding/modifying source code

Features:
- Detects if performing initial index or reindex
- Uses incremental indexing (only processes changes)
- Uploads configuration to running web app
- Includes instructions for setting up auto-indexing

**Important:** Tomcat must be running for reindexing to complete successfully!

## 🔄 Order of Operations

### Initial Setup (First Time Only)
```powershell
1. .\setup.ps1          # Configure everything and create initial index
2. .\start-opengrok.ps1 # Start services for use
3. Browse to http://127.0.0.1:8080/opengrok
```

### Daily Usage
```powershell
# Morning - Start work
.\start-opengrok.ps1

# After adding new code to C:\work\opengrok\data\src
.\reindex.ps1  # Update the index (Tomcat must be running!)

# Evening - Done for the day
.\stop-opengrok.ps1
```

### Updating Source Code and Index
```powershell
# Ensure services are running
.\start-opengrok.ps1

# Add/update repositories in C:\work\opengrok\data\src
cd C:\work\opengrok\data\src
git clone https://github.com/example/repo.git
# or
cd existing-repo
git pull

# Update the index
cd C:\work\opengrok
.\reindex.ps1

# Refresh browser to see changes
```

## ⚠️ Important Notes

1. **Indexing requires Tomcat running**: The indexer uploads configuration to the web app at the end, so Tomcat must be running during indexing.

2. **First run takes longer**: Initial indexing processes all files and can take several minutes. Subsequent reindexing is incremental and much faster.

3. **Source code location**: All code to be indexed must be under `C:\work\opengrok\data\src`

4. **Localhost only**: Services are configured to listen on 127.0.0.1 for security. External access requires additional configuration.

## 🔐 Credentials

Default credentials (stored in `users.txt`):
- **Admin Console**: admin / opengrok123
- **Manager Scripts**: manager / opengrok123
- **OpenGrok Web**: No authentication (public access)

## 🛠️ Troubleshooting

### Services won't start
```powershell
# Check if port 8080 is in use
netstat -an | findstr :8080

# Check Tomcat logs
type C:\work\opengrok\tomcat\logs\catalina.*.log
```

### Indexing fails
```powershell
# Ensure Tomcat is running first
.\start-opengrok.ps1

# Check OpenGrok logs
type C:\work\opengrok\data\logs\opengrok*.log

# Verify ctags is available
where ctags
```

### Can't access web interface
1. Ensure Tomcat is running: `.\start-opengrok.ps1`
2. Check if index exists: `dir C:\work\opengrok\data\index`
3. If no index, run: `.\reindex.ps1`

### Permission errors
- Run PowerShell as Administrator
- Check file permissions on `C:\work\opengrok\data`

## 📅 Setting Up Automatic Reindexing

To automatically reindex on a schedule, create a Windows Scheduled Task:

```powershell
# Create scheduled task for 2 AM daily reindexing
$action = New-ScheduledTaskAction -Execute "powershell.exe" `
    -Argument "-ExecutionPolicy Bypass -File C:\work\opengrok\reindex.ps1"
$trigger = New-ScheduledTaskTrigger -Daily -At 2:00AM
Register-ScheduledTask -TaskName "OpenGrok Reindex" `
    -Action $action -Trigger $trigger -RunLevel Highest
```

Note: Ensure Tomcat is running during the scheduled reindex time, or modify the task to start Tomcat first.

## 📁 Directory Structure

After running setup.ps1:
```
C:\work\opengrok\
├── dist\           # OpenGrok distribution files
├── tomcat\         # Tomcat installation
├── data\
│   ├── src\        # Source code to index (your repositories)
│   ├── index\      # Search index (created by indexer)
│   ├── etc\        # Configuration files
│   │   ├── configuration.xml
│   │   └── logging.properties
│   ├── logs\       # OpenGrok logs
│   └── suggester\  # Search suggestions data
├── setup.ps1       # Initial setup script
├── start-opengrok.ps1
├── stop-opengrok.ps1
├── reindex.ps1
├── users.txt       # Credentials documentation
├── SCRIPTS.md      # This file
└── PLAN.md         # Project plan

```

## 💡 Tips

- **Add source gradually**: Start with a few repositories, verify indexing works, then add more
- **Monitor logs**: Check both Tomcat and OpenGrok logs when troubleshooting
- **Backup configuration**: Save `data\etc\configuration.xml` after successful setup
- **Performance**: For large codebases, increase Java heap in `tomcat\bin\setenv.bat`

---
*Generated: 2025-09-02 | OpenGrok Windows Setup*