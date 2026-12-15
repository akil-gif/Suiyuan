@echo off
setlocal
pushd "%~dp0"
python -X utf8 tools\voices\gemini_tts.py %*
set code=%errorlevel%
popd
if "%~1"=="" pause
exit /b %code%
