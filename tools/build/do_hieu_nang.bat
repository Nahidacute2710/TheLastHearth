@echo off
rem Do hieu nang: choi vai phut (hoac bam Xem bot choi), thoat game la co bang so do.
rem Dat canh NamesInTheAsh_full_debug.exe.
cd /d "%~dp0"
if not exist "NamesInTheAsh_full_debug.exe" (
  echo Khong thay NamesInTheAsh_full_debug.exe canh file nay.
  pause
  exit /b 1
)
echo Hay choi vai phut o cac phong dong quai, roi thoat game bang nut Thoat.
start "" /wait "NamesInTheAsh_full_debug.exe" -- measure
start "" notepad "%APPDATA%\Godot\app_userdata\Names in the Ash\perf.txt"
