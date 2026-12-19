@echo off
cd /d "%~dp0"
set "PY=python"
where py >nul 2>nul && set "PY=py -3"
if not exist .venv (
  echo Ilk calistirma: kurulum yapiliyor, bir dakika surebilir...
  echo First run: setting things up, this takes a minute...
  %PY% -m venv .venv || goto nopython
  .venv\Scripts\python -m pip install -q -r requirements.txt
)
.venv\Scripts\python inimwhisper.py %*
if errorlevel 1 pause
exit /b
:nopython
echo Python 3 gerekli / Python 3 is needed: https://www.python.org/downloads/
echo ("Add python.exe to PATH" kutusunu isaretleyin / tick "Add python.exe to PATH")
pause
