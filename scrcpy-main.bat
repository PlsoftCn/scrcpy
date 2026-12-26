@echo off
chcp 936 >nul
title scrcpy 启动器
setlocal enabledelayedexpansion

set "EXE_DIR=D:\GtHbProj\scrcpy\build-out"
set "ADB_DIR=D:\GtHbProj\tools\platform-tools"
set "PATH=%EXE_DIR%;%ADB_DIR%;%PATH%"
set "SCRCPY_SERVER_PATH=%EXE_DIR%\scrcpy-server"
cd /d "%EXE_DIR%"
set "ADB=%ADB_DIR%\adb.exe"
set "TMPF=%TEMP%\_scrcpy_tmp.txt"
set "MAPF=D:\GtHbProj\scrcpy\last_ip.txt"
set "SCAN=D:\GtHbProj\scrcpy\scan_adb.ps1"
set "GWF=D:\GtHbProj\scrcpy\gw.ps1"
set "PS=powershell -NoProfile -ExecutionPolicy Bypass"

"%ADB%" start-server >nul 2>&1

echo ======================================
echo            scrcpy 投屏启动器
echo ======================================
echo   1. USB 数据线
echo   2. 无线 - 自动找地址，换热点也不怕
echo   3. 无线 - 手动填地址
echo ======================================

set "MODE=%SCRCPY_MODE%"
if defined MODE goto HAVE_MODE
set /p MODE=请输入 1 / 2 / 3 后回车，直接回车=2 : 
:HAVE_MODE
if "!MODE!"=="" set "MODE=2"
if "!MODE!"=="1" goto M_USB
if "!MODE!"=="3" goto M_MANUAL
if "!MODE!"=="2" goto M_AUTO
set "MODE=2"

:M_USB
echo.
echo [目标] USB 有线
"%ADB%" devices
set "TARGET="
set "SEL=-d"
"%ADB%" -d get-state >nul 2>&1
if errorlevel 1 set "SEL="
goto RUN

:M_AUTO
echo.
echo [目标] Wi-Fi 无线
set "TARGET="
set "SEL="
set "GW="

call :SETUP_BY_USB
if defined TARGET goto SAVED

call :FIND_CONNECTED
if defined TARGET goto SAVED

echo [1/3] mDNS 探测...
"%ADB%" mdns services > "%TMPF%" 2>nul
for /f "tokens=3" %%x in ('findstr /i "_adb" "%TMPF%"') do call :TRY %%x
del "%TMPF%" >nul 2>&1
if defined TARGET goto SAVED

echo [2/3] 按网络逐个找...
for /f "usebackq delims=" %%g in (`%PS% -File "%GWF%"`) do call :TRY_NET %%g
if defined TARGET goto SAVED

echo [3/3] 这个网络里没扫到，手工填一次吧，填过下次就记住了。
goto M_MANUAL_PROMPT

:M_MANUAL
echo.
echo [目标] Wi-Fi 无线 - 手动
set "TARGET="
set "SEL="
set "GW="
if exist "%MAPF%" (
  echo 以前用过的地址:
  type "%MAPF%"
  echo.
)

:M_MANUAL_PROMPT
set "IN="
set /p IN=请输入手机 IP，端口不用带，直接回车放弃 : 
if not defined IN goto FAIL
call :TRY !IN!
if not defined TARGET goto FAIL
if not defined GW call :GET_GW

:SAVED
if not defined GW call :GET_GW
if defined GW if defined TARGET (
  %PS% -Command "$f='%MAPF%'; $gw='!GW!'; $a='!TARGET!'; $l=@(); if (Test-Path $f) { $l = @(Get-Content $f | Where-Object { $_ -and (($_ -split '=')[0] -ne $gw) }) }; $l += ($gw + '=' + $a); Set-Content -Path $f -Value $l -Encoding ASCII"
  echo     已记住: !GW! 到 !TARGET!
)
goto RUN

:RUN
echo.
set "PEER="
if defined TARGET set "PEER=-s !TARGET!"
set "ARGS=%SCRCPY_ARGS%"
if defined ARGS goto HAVE_ARGS
set /p ARGS=直接回车=默认投屏，也可以填 scrcpy 参数 : 
:HAVE_ARGS
echo.
echo 将要执行: scrcpy !PEER! !SEL! --window-title=scrcpy !ARGS!
echo --------------------------------------
if defined SCRCPY_DRYRUN goto DRYRUN
"%EXE_DIR%\scrcpy.exe" !PEER! !SEL! --window-title=scrcpy !ARGS!
chcp 936 >nul
title scrcpy 启动器
echo --------------------------------------
echo scrcpy 已退出，返回码 %ERRORLEVEL%
pause
exit /b 0

:DRYRUN
echo 试运行模式，不真的投屏。
pause
exit /b 0

:FAIL
echo.
echo 没连上。常见原因:
echo   - 手机没开开发者选项里的 USB 调试
echo   - 手机重启过 5555 端口没了，插一次 USB 再跑这个脚本，会自动开端口
echo   - 手机和电脑不在同一个网络
echo   - 想一劳永逸就开手机上的 无线调试 配对一次，之后 mDNS 自动发现
pause
exit /b 1

:GET_GW
if defined GW exit /b 0
for /f "usebackq delims=" %%g in (`%PS% -File "%GWF%"`) do if not defined GW set "GW=%%g"
exit /b 0

:SETUP_BY_USB
"%ADB%" -d get-state >nul 2>&1
if errorlevel 1 exit /b 1
echo [0/3] 检测到 USB，先把手机切到无线 5555...
"%ADB%" -d tcpip 5555 >nul 2>&1
ping -n 3 127.0.0.1 >nul
"%ADB%" -d shell ip route > "%TMPF%" 2>nul
set "IP="
for /f "tokens=9" %%i in ('findstr /i "wlan0" "%TMPF%"') do if not defined IP set "IP=%%i"
if not defined IP for /f "tokens=9" %%i in ('findstr /i "wlan1" "%TMPF%"') do if not defined IP set "IP=%%i"
if not defined IP for /f "tokens=9" %%i in ('findstr /i "ap0" "%TMPF%"') do if not defined IP set "IP=%%i"
del "%TMPF%" >nul 2>&1
if defined IP echo     手机地址: !IP!
if defined IP call :TRY !IP!
exit /b 0

:TRY_NET
set "GW=%~1"
if not defined GW exit /b 1
if defined TARGET exit /b 0
echo     网络 !GW!
echo       先试网关本身 - 电脑连手机热点时网关就是手机
call :TRY !GW!
if defined TARGET exit /b 0
if exist "%MAPF%" (
  for /f "usebackq tokens=1,2 delims==" %%a in ("%MAPF%") do (
    if /i "%%a"=="!GW!" if not defined TARGET call :TRY %%b
  )
)
if defined TARGET exit /b 0
if exist "%SCAN%" (
  echo       扫这个网段的 5555...
  for /f "usebackq delims=" %%i in (`%PS% -File "%SCAN%" -Gateway !GW!`) do (
    if not defined TARGET call :TRY %%i
  )
)
exit /b 0

:FIND_CONNECTED
for /f "skip=1 tokens=1,2" %%a in ('"%ADB%" devices') do (
  if "%%b"=="device" (
    echo %%a | findstr ":" >nul
    if not errorlevel 1 if not defined TARGET set "TARGET=%%a"
  )
)
if defined TARGET (
  echo [0/3] 已经连着: !TARGET!
  exit /b 0
)
exit /b 0

:TRY
if "%~1"=="" exit /b 1
if defined TARGET exit /b 0
echo %~1 | findstr ":" >nul
if errorlevel 1 (
  "%ADB%" connect %~1:5555 > "%TMPF%" 2>&1
  set "CAND=%~1:5555"
) else (
  "%ADB%" connect %~1 > "%TMPF%" 2>&1
  set "CAND=%~1"
)
findstr /i /c:"connected to" "%TMPF%" >nul
if errorlevel 1 (
  del "%TMPF%" >nul 2>&1
  exit /b 1
)
del "%TMPF%" >nul 2>&1
set "TARGET=!CAND!"
echo       连上了: !CAND!
exit /b 0