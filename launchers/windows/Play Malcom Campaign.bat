@echo off
setlocal
title Unreal Gold 227i - Malcom Campaign
pushd "%~dp0System" || goto missing
for %%F in (Unreal.exe UCC.exe Trail.u TrailScout.ini User.ini) do if not exist "%%F" goto missing_here
if not exist "..\TrailMalcom\Classes\MalcomScout.uc" goto missing_here
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Prepare Malcom.ps1"
if errorlevel 1 (
 echo.
 echo Malcom could not be prepared. Your previous Trail launcher still works.
 echo Please send the System\MalcomBuild.log or System\UCC.log and the error above.
 pause
 popd
 exit /b 1
)
echo.
echo Launching Unreal Gold with Malcom and extra supplies...
start "" /wait ".\Unreal.exe" INI=Malcom.ini USERINI=User.ini
if errorlevel 1 (
 echo Game stopped unexpectedly. Please keep System\Unreal.log.
 pause
)
popd
exit /b
:missing_here
popd
:missing
echo Extract the entire ZIP into your existing Unreal Gold 227i folder.
echo You must already have the working Trail Campaign v1 installed.
pause
exit /b 1
