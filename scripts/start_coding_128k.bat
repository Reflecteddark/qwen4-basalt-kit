@echo off
chcp 65001 >nul
setlocal EnableExtensions

set "KIT_ROOT=%~dp0.."
for %%I in ("%KIT_ROOT%") do set "KIT_ROOT=%%~fI"
set "CFG=%KIT_ROOT%\configs\basalt_coding_128k.json"
set "ENV_FILE=%KIT_ROOT%\.env"

set "BASALT_DIR=C:\Basalt"
set "BASALT_EXE=C:\Basalt\basalt-v0.7.3-windows-x64\bin\basalt.exe"
set "BASALT_PYTHON=python"

if exist "%ENV_FILE%" (
    for /f "usebackq eol=# tokens=1,* delims==" %%A in ("%ENV_FILE%") do (
        if /i "%%A"=="BASALT_DIR" set "BASALT_DIR=%%B"
        if /i "%%A"=="BASALT_EXE" set "BASALT_EXE=%%B"
        if /i "%%A"=="BASALT_PYTHON" set "BASALT_PYTHON=%%B"
    )
)

if not exist "%BASALT_EXE%" (
    echo [Basalt Coding] ERROR: basalt.exe not found at "%BASALT_EXE%". Update .env.
    exit /b 1
)

if /i "%~1"=="--headless" (
    shift
    echo [Basalt Coding] Launching headless on http://127.0.0.1:8082 ...
    start "" /B conhost.exe --headless cmd /c "cd /d ""%BASALT_DIR%"" && ""%BASALT_EXE%"" serve --python ""%BASALT_PYTHON%"" --config ""%CFG%"""
    exit /b 0
)

title Basalt v0.7.3 - Coding + Vision (Qwen4-35B-A3B NVFP4, 128K, :8082)
cd /d "%BASALT_DIR%"
echo [Basalt Coding] Starting Swift-Qwen4-35B-A3B-NVFP4 ^(128K, kv=nvfp4, vision=dynamic, reasoning=high^) on http://127.0.0.1:8082 ...
"%BASALT_EXE%" serve --python "%BASALT_PYTHON%" --config "%CFG%" %*
endlocal
