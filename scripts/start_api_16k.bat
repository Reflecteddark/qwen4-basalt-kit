@echo off
chcp 65001 >nul
setlocal EnableExtensions

set "KIT_ROOT=%~dp0.."
for %%I in ("%KIT_ROOT%") do set "KIT_ROOT=%%~fI"
set "CFG=%KIT_ROOT%\configs\basalt_api_16k.json"
set "ENV_FILE=%KIT_ROOT%\.env"

set "BASALT_DIR=C:\Basalt"
set "BASALT_EXE=C:\Basalt\basalt-v0.7.3-windows-x64\bin\basalt.exe"
set "BASALT_PYTHON=python"
set "BASALT_API_KEY="

if exist "%ENV_FILE%" (
    for /f "usebackq eol=# tokens=1,* delims==" %%A in ("%ENV_FILE%") do (
        if /i "%%A"=="BASALT_DIR" set "BASALT_DIR=%%B"
        if /i "%%A"=="BASALT_EXE" set "BASALT_EXE=%%B"
        if /i "%%A"=="BASALT_PYTHON" set "BASALT_PYTHON=%%B"
        if /i "%%A"=="BASALT_API_KEY" set "BASALT_API_KEY=%%B"
    )
)

if not exist "%BASALT_EXE%" (
    echo [Basalt API] ERROR: basalt.exe not found at "%BASALT_EXE%". Update .env.
    exit /b 1
)
if "%BASALT_API_KEY%"=="" (
    echo [Basalt API] ERROR: BASALT_API_KEY is missing in .env ^(fail-closed^).
    exit /b 1
)
if /i "%BASALT_API_KEY%"=="change-me-local-secret" (
    echo [Basalt API] WARNING: Using default BASALT_API_KEY from .env.example. Replace it in .env.
)

if /i "%~1"=="--headless" (
    shift
    echo [Basalt API] Launching headless on http://127.0.0.1:8081 ...
    start "" /B conhost.exe --headless cmd /c "cd /d ""%BASALT_DIR%"" && ""%BASALT_EXE%"" serve --python ""%BASALT_PYTHON%"" --config ""%CFG%"" --lazy --api-key ""%BASALT_API_KEY%"""
    exit /b 0
)

title Basalt v0.7.3 - Fast API (Qwen4-35B-A3B NVFP4, 16K, 2 slots, :8081)
cd /d "%BASALT_DIR%"
echo [Basalt API] Starting Swift-Qwen4-35B-A3B-NVFP4 ^(16K, kv=int8, 2 slots, lazy+idle-unload 600s^) on http://127.0.0.1:8081 ...
"%BASALT_EXE%" serve --python "%BASALT_PYTHON%" --config "%CFG%" --lazy --api-key "%BASALT_API_KEY%" %*
endlocal
