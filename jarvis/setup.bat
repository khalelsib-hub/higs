@echo off
cd /d "%~dp0"
where py >nul 2>nul
if errorlevel 1 (
  echo Installing Python...
  winget install -e --id Python.Python.3.12 --accept-source-agreements --accept-package-agreements
  echo.
  echo Python is installed. Close this window and open setup.bat again.
  pause
  exit /b
)
py -3 -c "import sys; sys.exit(sys.version_info < (3, 11))"
if errorlevel 1 (
  echo Jarvis needs Python 3.11 or newer. Get it from https://www.python.org/downloads/
  pause
  exit /b
)
if not exist .venv py -3 -m venv .venv
.venv\Scripts\python -m pip install -r requirements.txt
if errorlevel 1 (
  echo Something failed to install. The reason is above.
  pause
  exit /b
)
.venv\Scripts\python jarvis.py --setup
pause
