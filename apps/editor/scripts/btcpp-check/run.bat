@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1
set "here=%CD%"
set "BTCPP_CORPUS=%here%\.cache"
set "BTCPP_OUT=%here%\.out"
set "status=0"

echo Fetching the Nav2 corpus...
call :corpus humble 3c3db59d6969d8ecee8e68468693d006397f4a0c || goto failed
call :corpus jazzy 58e4019eb149ed4387938d9cd13f38659b86f754 || goto failed

echo Exporting with the editor...
if exist ".out\" rmdir /s /q ".out"
if exist ".out\" goto failed
cd /d "%here%\..\.." || goto failed
call npx vitest run --config scripts/btcpp-check/vitest.config.ts --reporter=dot --silent=false
if errorlevel 1 goto failed
cd /d "%here%" || goto failed
call :checker jazzy 4 behaviortree-cpp OFF || goto failed
call :checker humble 3 behaviortree-cpp-v3 ON || goto failed
popd
exit /b %status%

:corpus
set "base=https://raw.githubusercontent.com/ros-navigation/navigation2/%~2"
set "dest=.cache\nav2-%~1"
call :fetch "nav2_behavior_tree/nav2_tree_nodes.xml" "%dest%\nav2_tree_nodes.xml" || exit /b 1
for %%T in (
    follow_point
    nav_to_pose_with_consistent_replanning_and_if_path_becomes_invalid
    navigate_through_poses_w_replanning_and_recovery
    navigate_to_pose_w_replanning_and_recovery
    navigate_to_pose_w_replanning_goal_patience_and_recovery
    navigate_w_recovery_and_replanning_only_if_path_becomes_invalid
    navigate_w_replanning_distance
    navigate_w_replanning_only_if_goal_is_updated
    navigate_w_replanning_only_if_path_becomes_invalid
    navigate_w_replanning_speed
    navigate_w_replanning_time
    odometry_calibration
) do (
    call :fetch "nav2_bt_navigator/behavior_trees/%%T.xml" "%dest%\trees\%%T.xml"
    if errorlevel 1 exit /b 1
)
exit /b 0

:fetch
if not exist "%~2" goto download
if %~z2 GTR 0 exit /b 0
:download
curl.exe -fsSL --create-dirs -o "%~2.part" "%base%/%~1" || exit /b 1
move /y "%~2.part" "%~2" >nul || exit /b 1
exit /b 0

:checker
set "distro=%~1"
echo Building BT.CPP v%~2 checker for %distro%...
docker build -q -t "btcpp-check:%distro%" --build-arg DISTRO=%distro% --build-arg BT_PACKAGE=%~3 --build-arg BTCPP_V3=%~4 . >nul
if errorlevel 1 exit /b 1
set "models=--models /corpus/nav2-%distro%/nav2_tree_nodes.xml"
if exist "nav2-%distro%-overrides.xml" set "models=--models /fixes/nav2-%distro%-overrides.xml %models%"
call :run --label "Nav2 %distro% originals (control)" %models% /corpus/nav2-%distro%/trees
call :run --label "Nav2 %distro% exported as v%~2" %models% /out/v%~2/nav2
call :run --label "behavior3 examples exported as v%~2" /out/v%~2/examples
exit /b 0

:run
docker run --rm -v "%BTCPP_CORPUS%:/corpus:ro" -v "%BTCPP_OUT%:/out:ro" -v "%here%:/fixes:ro" "btcpp-check:%distro%" %*
if errorlevel 1 set "status=1"
exit /b 0

:failed
popd
exit /b 1
