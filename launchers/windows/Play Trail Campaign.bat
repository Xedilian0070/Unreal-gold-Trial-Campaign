@echo off
setlocal
title Unreal Gold 227i - Trail Campaign
pushd "%~dp0System" || goto missing
for %%F in (Unreal.exe Trail.u TrailScout.ini TrailSolo.ini User.ini ..\Maps\Vortex2.unr) do if not exist "%%F" goto missing
echo.
echo    UNREAL GOLD    /    TRAIL CAMPAIGN
echo.
echo    1    Scout companion and extra supplies
echo    2    Solo with extra supplies
echo    Q    Exit
echo.
choice /c 12Q /n /m "Choose 1, 2 or Q: "
if errorlevel 3 exit /b
if errorlevel 2 goto solo
set "profile=TrailScout.ini"
goto play
:solo
set "profile=TrailSolo.ini"
:play
start "" /wait ".\Unreal.exe" INI=%profile% USERINI=User.ini
if errorlevel 1 (
 echo Game stopped. Save System\Unreal.log before starting again.
 pause
)
popd
exit /b
:missing
echo Extract this update beside Play Unreal Gold.bat in the 227i portable folder.
pause
exit /b 1
