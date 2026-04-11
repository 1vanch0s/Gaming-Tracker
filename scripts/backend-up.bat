@echo off
call "%~dp0_config.bat"

echo Starting backend and database...
cd /d "%BACKEND_DIR%"
docker compose up -d --build