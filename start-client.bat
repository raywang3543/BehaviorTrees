@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1
set "client=apps\editor-desktop"
if not exist "apps\editor\node_modules\.bin\vite.cmd" goto install
if exist "%client%\node_modules\electron\shared-runtime.cjs" goto launch
:install
call pnpm run setup:desktop
if errorlevel 1 goto failed
:launch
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
