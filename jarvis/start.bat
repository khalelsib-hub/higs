@echo off
title Jarvis
cd /d "%~dp0"
if not exist .venv (
  echo Open setup.bat first.
  pause
  exit /b
)
.venv\Scripts\python jarvis.py %*
pause
