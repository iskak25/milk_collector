@echo off
chcp 65001 >nul
echo.
echo  Windows-сборка не работает из папки с кириллицей (сутчу).
echo  Запуск из C:\Users\Admin\milk_collector
echo.

set SRC=%~dp0
set DEST=C:\Users\Admin\milk_collector

if not exist "%DEST%" mkdir "%DEST%"
robocopy "%SRC%" "%DEST%" /MIR /XD build .dart_tool .idea /NFL /NDL /NJH /NJS >nul

cd /d "%DEST%"
call flutter pub get --offline
call flutter run -d windows
