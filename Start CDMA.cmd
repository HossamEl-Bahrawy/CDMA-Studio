@echo off
setlocal
cd /d "%~dp0"
where matlab.exe >nul 2>nul
if errorlevel 1 (
    if exist "%ProgramFiles%\MATLAB\R2024a\bin\matlab.exe" (
        start "" "%ProgramFiles%\MATLAB\R2024a\bin\matlab.exe" -sd "%CD%" -r START_CDMA
        exit /b
    )
    echo Open START_CDMA.m in MATLAB and press Run.
    pause
    exit /b 1
)
start "" matlab.exe -sd "%CD%" -r START_CDMA
