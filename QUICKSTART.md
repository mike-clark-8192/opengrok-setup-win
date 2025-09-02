# OpenGrok Quick Start

## First Time Setup (5 minutes)
```powershell
.\setup.ps1          # Configure and index
.\start-opengrok.ps1 # Start services
```
Browse to: http://127.0.0.1:8080/opengrok

## Daily Usage
```powershell
.\start-opengrok.ps1  # Morning - start
.\reindex.ps1         # After adding code (Tomcat must be running!)
.\stop-opengrok.ps1   # Evening - stop
```

## Scripts Overview

| Script | Purpose | When to Run |
|--------|---------|-------------|
| `setup.ps1` | Initial configuration + first index | Once only |
| `start-opengrok.ps1` | Start Tomcat/OpenGrok | Each work session |
| `stop-opengrok.ps1` | Stop all services | End of session |
| `reindex.ps1` | Update search index | After code changes |

## Key Points
- **Source code goes in:** `C:\work\opengrok\data\src\`
- **Tomcat must be running** when you run `reindex.ps1`
- **Credentials:** admin / opengrok123 (see users.txt)
- **Services run on localhost only** (127.0.0.1:8080)

## Adding Code to Index
```powershell
cd C:\work\opengrok\data\src
git clone https://github.com/example/repo.git
cd ..\..\
.\reindex.ps1  # Update index
```

## Troubleshooting
- **Can't connect?** Run `.\start-opengrok.ps1`
- **No search results?** Run `.\reindex.ps1`
- **Port conflict?** Check if 8080 is in use: `netstat -an | findstr :8080`
- **Check logs:** `C:\work\opengrok\data\logs\` and `C:\work\opengrok\tomcat\logs\`

---
*For detailed documentation, see [SCRIPTS.md](SCRIPTS.md)*