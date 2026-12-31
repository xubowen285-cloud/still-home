@echo off
setlocal
if /I "%~1"=="--headless-smoke" goto smoke
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0tools\launch-r102-source.ps1"
goto done
:smoke
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0tools\launch-r102-source.ps1" -HeadlessSmoke
:done
set "rc=%ERRORLEVEL%"
if not "%rc%"=="0" if /I not "%~1"=="--headless-smoke" pause
exit /b %rc%
