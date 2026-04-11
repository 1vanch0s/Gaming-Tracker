@echo off
call "%~dp0_config.bat"

echo Stopping backend and database...
cd /d "%BACKEND_DIR%"
docker compose down