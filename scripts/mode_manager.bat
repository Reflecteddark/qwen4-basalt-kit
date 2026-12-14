@echo off
chcp 65001 >nul
setlocal EnableExtensions

set "SCRIPT_DIR=%~dp0"

:MENU
cls
echo ============================================================
echo   Qwen4-35B-A3B Local Kit - Basalt v0.7.3 Mode Manager
echo ============================================================
echo.
echo   [1] Fast API Mode       (:8081, 16K, kv=int8, 2 slots, lazy)
echo   [2] Coding + Vision     (:8082, 128K, kv=nvfp4, OpenCode)
echo   [3] Stop Basalt         (free VRAM)
echo   [4] Status and VRAM     (health check + nvidia-smi)
echo   [0] Exit
echo.
set /p "CHOICE=Select mode [0-4]: "

if "%CHOICE%"=="1" goto MODE_API
if "%CHOICE%"=="2" goto MODE_CODING
if "%CHOICE%"=="3" goto MODE_STOP
if "%CHOICE%"=="4" goto MODE_STATUS
if "%CHOICE%"=="0" exit /b 0
goto MENU

:STOP_BASALT
taskkill /F /IM basalt.exe >nul 2>&1
timeout /t 2 /nobreak >nul
goto :EOF

:MODE_API
echo.
echo Switching to Fast API Mode (:8081)...
call :STOP_BASALT
call "%SCRIPT_DIR%start_api_16k.bat" --headless
timeout /t 3 /nobreak >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%watchdog.ps1" -Mode api -CheckOnly
pause
goto MENU

:MODE_CODING
echo.
echo Switching to Coding + Vision Mode (:8082)...
call :STOP_BASALT
call "%SCRIPT_DIR%start_coding_128k.bat" --headless
timeout /t 3 /nobreak >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%watchdog.ps1" -Mode coding -CheckOnly
pause
goto MENU

:MODE_STOP
echo.
echo Stopping Basalt...
call :STOP_BASALT
echo [OK] Basalt stopped. VRAM released.
pause
goto MENU

:MODE_STATUS
echo.
echo --- Basalt API (:8081) ---
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%watchdog.ps1" -Mode api -CheckOnly
echo --- Basalt Coding (:8082) ---
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%watchdog.ps1" -Mode coding -CheckOnly
echo --- GPU VRAM ---
where nvidia-smi >nul 2>&1 && nvidia-smi --query-gpu=name,memory.used,memory.free,memory.total,utilization.gpu --format=csv,noheader
echo.
pause
goto MENU
