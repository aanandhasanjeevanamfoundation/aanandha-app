@echo off
REM LIVE app: talks to Render (https://aanandha-sanjeevanam.onrender.com/api).
REM No API_URL override, so the app's default (Render) is used.
cd /d "%~dp0"
flutter build apk --release --split-per-abi
echo.
echo APK: build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
