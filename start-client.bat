@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1
set "client=apps\editor-desktop"
if not exist "%client%\node_modules\.bin\electron.cmd" (
    call pnpm install --frozen-lockfile
    if errorlevel 1 goto failed
)
if not exist "%client%\dist\web\index.html" (
    call pnpm --filter @behaviortrees/editor-desktop build
    if errorlevel 1 goto failed
)
node "%client%\node_modules\electron\cli.js" "%client%" %*
set "rc=%errorlevel%"
popd
exit /b %rc%

:failed
popd
exit /b 1
