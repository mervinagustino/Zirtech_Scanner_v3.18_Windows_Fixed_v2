@echo off
setlocal
cd /d "%~dp0"

echo ============================================================
echo Zirtech Scanner - Windows release build v3.18
echo ============================================================

where flutter >nul 2>&1
if errorlevel 1 (
  echo ERROR: Flutter is not on PATH.
  echo Install Flutter for Windows, add flutter\bin to PATH, then run flutter doctor -v.
  echo Also install Visual Studio with the Desktop development with C++ workload and Windows SDK.
  set "BUILD_EXIT=1"
  goto finish
)

if not exist "%~dp0build_windows.ps1" (
  echo ERROR: build_windows.ps1 is missing from the project folder.
  set "BUILD_EXIT=1"
  goto finish
)

powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0build_windows.ps1"
set "BUILD_EXIT=%ERRORLEVEL%"

:finish
if "%BUILD_EXIT%"=="0" (
  echo.
  echo SUCCESS: See dist\Zirtech_Scanner_Windows_v3.18.zip
) else (
  echo.
  echo BUILD FAILED with exit code %BUILD_EXIT%.
  echo Review the error above, then check Flutter, Visual Studio C++ workload, and Windows SDK.
)
echo.
pause
exit /b %BUILD_EXIT%
