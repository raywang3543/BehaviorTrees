@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1
echo Building classic editor with gulp...
call :classic
if errorlevel 1 goto failed

cd /d "%~dp0" || goto failed
echo Building content site with Astro...
call pnpm --filter @behaviortrees/site... --filter @behaviortrees/devtools install --frozen-lockfile
if errorlevel 1 goto failed
call pnpm exec turbo run build --filter=@behaviortrees/site
if errorlevel 1 goto failed

echo Assembling deploy...
if not exist "apps\editor-classic\build\index.html" goto failed
if not exist "apps\site\dist\" goto failed
node -e "const fs=require('node:fs'); fs.rmSync('deploy',{recursive:true,force:true}); for(const src of ['apps/editor-classic/build','apps/site/dist']) fs.cpSync(src,'deploy',{recursive:true}); for(const f of ['package.json','desktop.js']) fs.rmSync('deploy/'+f,{force:true})"
if errorlevel 1 goto failed
dir /b deploy
popd
exit /b 0

:classic
setlocal
rem Scope the older Node installation to gulp, leaving pnpm on the main PATH.
if defined CLASSIC_NODE_DIR set "PATH=%CLASSIC_NODE_DIR%;%PATH%"
node -e "const v=Number(process.versions.node.split('.')[0]); if(v<16 || v>=23) { console.error('Set CLASSIC_NODE_DIR to a Node.js 16-22 installation directory.'); process.exit(1) }"
if errorlevel 1 exit /b 1
cd /d "apps\editor-classic" || exit /b 1
if not exist "node_modules\.bin\gulp.cmd" (
    call npm install --ignore-scripts --no-audit --no-fund
    if errorlevel 1 exit /b 1
)
if not exist "bower_components\" (
    call npx --yes bower install --config.interactive=false
    if errorlevel 1 exit /b 1
)
call node_modules\.bin\gulp.cmd build
exit /b %errorlevel%

:failed
echo Site build failed. 1>&2
popd
exit /b 1
