@echo off
rem Xem bot choi: mo thang trang chon bot. Dat canh NamesInTheAsh_full_debug.exe.
cd /d "%~dp0"
if not exist "NamesInTheAsh_full_debug.exe" (
  echo Khong thay NamesInTheAsh_full_debug.exe canh file nay.
  pause
  exit /b 1
)
start "" "NamesInTheAsh_full_debug.exe" -- watch_bot
