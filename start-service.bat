@echo off
setlocal EnableExtensions DisableDelayedExpansion
if /i "%~1"=="-h" goto usage
if /i "%~1"=="--help" goto usage
goto start

:usage
echo Usage: %~nx0 [port]  Default port 7007
exit /b 0

:start
if not "%~2"=="" goto invalid
set "port=%~1"
if not defined port set "port=7007"
where node.exe >nul 2>&1 || (
    echo Install Node.js first. 1>&2
    exit /b 1
)
node -e "const p=process.env.port; if (!/^[1-9][0-9]{0,4}$/.test(p) || Number(p)>65535) process.exit(2)"
if errorlevel 1 goto invalid
set "url=http://127.0.0.1:%port%/"
node -e "fetch(process.env.url+'examples/enemy-patrol.json',{signal:AbortSignal.timeout(2000)}).then(r=>r.ok?r.text():'').then(s=>process.exit(s.includes('\x22enemy-patrol\x22') && s.includes('\x22custom_nodes\x22')?0:1)).catch(()=>process.exit(1))"
if not errorlevel 1 (
    echo Already running at %url%
    exit /b 0
)
pushd "%~dp0" || exit /b 1
node -e "if(!process.version.startsWith('v24.')) { console.error('Install Node.js 24 and pnpm.'); process.exit(1) }"
if errorlevel 1 goto failed
call pnpm install --frozen-lockfile --prefer-offline
if errorlevel 1 goto failed
call pnpm --filter behaviortrees build
if errorlevel 1 goto failed
echo Starting %url%
call pnpm --filter @behaviortrees/editor dev --host 127.0.0.1 --port %port% --strictPort
set "rc=%errorlevel%"
popd
exit /b %rc%

:failed
popd
exit /b 1

:invalid
echo Usage: %~nx0 [port from 1 to 65535] 1>&2
exit /b 2
