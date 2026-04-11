@echo off
call "%~dp0_config.bat"

echo Running Flutter on Android Emulator...
cd /d "%FLUTTER_DIR%"
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1