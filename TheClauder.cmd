@echo off
rem TheClauder (Electron) launcher: double-click to start. No administrator rights needed.
setlocal
set "APP=%~dp0"
set "EXE=%APP%node_modules\electron\dist\electron.exe"

if not exist "%EXE%" (
    echo First start: installing dependencies, please wait...
    pushd "%APP%"
    call npm install
    popd
)
if not exist "%EXE%" (
    echo.
    echo Could not find Electron. Make sure Node.js is installed, then run "npm install" in this folder.
    pause
    exit /b 1
)

start "" "%EXE%" "%APP%." %*
exit /b 0
