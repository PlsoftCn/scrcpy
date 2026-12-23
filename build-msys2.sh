#!/bin/bash
# scrcpy 本地编译脚本（在 MSYS2 UCRT64 环境下执行）
set -e

export JAVA_HOME=/d/GtHbProj/tools/jdk-25/jdk-25.0.5.1+2
export PATH="$JAVA_HOME/bin:$PATH"
export ANDROID_HOME=/d/GtHbProj/tools/android-sdk
export ANDROID_SDK_ROOT="$ANDROID_HOME"

cd /d/GtHbProj/scrcpy

# 1) 配置（已配置过会跳过）
if [ ! -d build ]; then
  meson setup build --buildtype=release --strip
fi

# 2) 编译客户端 + 服务端
ninja -C build

echo "=== 产物 ==="
ls -lh build/scrcpy.exe 2>/dev/null || true
ls -lh build/server/scrcpy-server 2>/dev/null || true