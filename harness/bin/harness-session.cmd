@echo off
setlocal
set "SCRIPT=%~dp0harness-session"
set "SCRIPT=%SCRIPT:\=/%"
if exist "%ProgramFiles%\Git\bin\bash.exe" (
  "%ProgramFiles%\Git\bin\bash.exe" "%SCRIPT%" %*
  exit /b %ERRORLEVEL%
)
where bash.exe >nul 2>nul
if errorlevel 1 (
  echo error: Git Bash not found 1>&2
  exit /b 2
)
bash.exe "%SCRIPT%" %*
exit /b %ERRORLEVEL%
