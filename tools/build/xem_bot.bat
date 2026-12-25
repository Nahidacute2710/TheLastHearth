@echo off
rem Xem bot choi: mo thang trang chon bot. Dat canh TheLastHearth_full_debug.exe.
cd /d "%~dp0"
if not exist "TheLastHearth_full_debug.exe" (
  echo Khong thay TheLastHearth_full_debug.exe canh file nay.
  pause
  exit /b 1
)
start "" "TheLastHearth_full_debug.exe" -- watch_bot
