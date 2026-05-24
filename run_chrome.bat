@echo off
cd /d "%~dp0"
flutter pub get --offline
flutter run -d chrome
