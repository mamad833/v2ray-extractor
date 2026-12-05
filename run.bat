@echo off
title V2Ray Telegram Extractor
echo ========================================================
echo   Running V2Ray Telegram Extractor (VPN Compatible)
echo ========================================================
echo Opening browser at http://localhost:8080 ...
start "" "http://localhost:8080"
dart bin/server.dart
pause
