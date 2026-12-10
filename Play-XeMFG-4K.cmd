@echo off
setlocal
pushd "%~dp0" || exit /b 1
if not exist "bin\winmm.dll" (
    echo Run Install-XeMFG.ps1 first and use the launcher in the destination directory.
    popd
    exit /b 1
)
call "%~dp0series-x.cmd" %*
set "result=%errorlevel%"
popd
exit /b %result%
