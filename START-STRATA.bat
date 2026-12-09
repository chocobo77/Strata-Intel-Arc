@echo off
rem Strata terminal launcher (source checkout 0.2.28). ASCII only: cmd reads .bat in the OEM code page.
rem
rem After you build the engine yourself, register it ONCE (folder must hold strata.exe, BUILD.json, dlls):
rem   cd /d "%~dp0terminal"
rem   .venv\Scripts\python.exe strata.py components add-build "D:\path\to\your\build-folder"
rem
rem Then:
rem   .venv\Scripts\python.exe strata.py launch --model-path D:\path\to\your\model --plan
rem   .venv\Scripts\python.exe strata.py launch --model-path D:\path\to\your\model
title Strata terminal
set "PYTHONUTF8=1"
cd /d "%~dp0terminal"
if "%1"=="" goto show
".venv\Scripts\python.exe" strata.py %*
goto end

:show
echo Examples (run this bat with arguments, e.g. START-STRATA.bat launch --plan ...):
echo   strata launch --model-path D:\path\to\your\model --plan
echo   strata launch --model-path D:\path\to\your\model
echo   strata components engines
echo   strata launch --status
echo.
".venv\Scripts\python.exe" strata.py components engines
".venv\Scripts\python.exe" strata.py doctor

:end
pause
