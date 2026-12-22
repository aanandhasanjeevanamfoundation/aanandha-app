@echo off
REM TEST app: talks to the server on this PC (as_backend, npm start).
REM Phone and PC must be on the same Wi-Fi. Change the IP if your PC IP changes.
set PC_IP=192.168.31.7
cd /d "%~dp0"
flutter run --dart-define=API_URL=http://%PC_IP%:3000/api %*
