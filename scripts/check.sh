#!/bin/sh
set -eu
root=${1:?Expected installation directory}
case "$root" in /*) ;; *) echo 'Use absolute path' >&2; exit 2;; esac
cd "$root"
if [ ! -f MaaYuan ] && [ ! -f debug/maa.log ]; then
  echo 'No MaaYuan or debug/maa.log here. Check root.' >&2
  exit 2
fi
uname -sm
if command -v sw_vers >/dev/null; then sw_vers -productVersion; fi
if [ -f MaaYuan ]; then
  file ./MaaYuan
  if [ -x MaaYuan ]; then echo 'Executable=yes'; else echo 'Executable=no'; fi
else echo 'Binary missing'; fi
for runtime in /usr/local/share/dotnet/shared/Microsoft.NETCore.App/* "$HOME"/.dotnet/shared/Microsoft.NETCore.App/*; do
  if [ -d "$runtime" ]; then echo "Runtime=${runtime##*/}"; fi
done
if [ -f debug/maa.log ]; then
  ls -lT debug/maa.log 2>/dev/null | awk '{print "LogModified=" $6,$7,$8,$9}'
  tail -n 400 debug/maa.log | grep -Eio 'cannot bind|adb server version|offline|unauthorized|exception|failed|error|timeout|agent|pip|copilot|resource|ocr' | tr '[:upper:]' '[:lower:]' | sort | uniq -c
else echo 'Log missing'; fi
