#!/bin/bash
# 把自编译产物 + 依赖 DLL 打包成一个可直接运行的目录
set -e
cd /d/GtHbProj/scrcpy

OUT=/d/GtHbProj/scrcpy/build-out
rm -rf "$OUT"
mkdir -p "$OUT"

cp build/app/scrcpy.exe "$OUT/"
cp build/server/scrcpy-server "$OUT/"

# 收集 ldd 里来自 ucrt64 的 DLL
ldd build/app/scrcpy.exe | grep 'ucrt64' | sed 's/.*=> //; s/ (0x.*//' | while read -r dll; do
  [ -f "$dll" ] && cp -f "$dll" "$OUT/"
done

echo "=== 打包完成 ==="
ls -lh "$OUT"