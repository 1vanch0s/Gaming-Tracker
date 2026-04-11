@echo off
call "%~dp0_config.bat"

echo Showing backend logs...
cd /d "%BACKEND_DIR%"
docker compose logs -f api