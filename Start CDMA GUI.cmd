@echo off
setlocal
cd /d "%~dp0"
set "ML=%ProgramFiles%\MATLAB\R2024a\bin\matlab.exe"
if not exist "%ML%" (
  where matlab.exe >nul 2>nul
  if errorlevel 1 (
    echo MATLAB R2024a is required. Open START_GUI.m in MATLAB.
    pause
    exit /b 1
  )
  set "ML=matlab.exe"
)
if /i "%~1"=="--smoke" goto verify
start "" "%ML%" -sd "%CD%" -r "START_GUI"
exit /b %errorlevel%
:verify
"%ML%" -wait -sd "%CD%" -logfile "%CD%\WindowsLauncher.log" -r "try, a=START_GUI();addpath('Tests/GUI');launcher_smoke(a);pause(1);exit(0);catch ex,disp(getReport(ex,'extended','hyperlinks','off'));exit(1);end"
exit /b %errorlevel%