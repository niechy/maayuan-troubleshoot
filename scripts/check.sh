#!/bin/sh
set -eu
root=${1:?Expected installation directory}
case "$root" in /*) ;; *) echo 'Use absolute path' >&2; exit 2;; esac
cd "$root"
if [ ! -f MaaYuan ] && [ ! -f debug/maa.log ]; then
  echo 'No MaaYuan or debug/maa.log here. Check root.' >&2
  exit 2
fi
check_version() {
  localver=$(plutil -extract version raw -o - ./interface.json 2>/dev/null) || localver=''
  pattern='^v?[0-9]+\.[0-9]+\.[0-9]+(-beta\.?[0-9]+)?$'
  if ! printf '%s' "$localver" | grep -Eq "$pattern" || [ "$(printf '%s' "$localver" | wc -l)" -ne 0 ]; then
    echo 'VersionStatus=unknown-local'; return
  fi
  case "$localver" in *-beta*) channel=beta;; *) channel=stable;; esac
  case "$(uname -m)" in arm64) arch=arm64;; x86_64) arch=amd64;; *) echo 'VersionStatus=unknown-arch'; return;; esac
  echo "Local=$localver Channel=$channel Arch=$arch"
  if [ "${2:-}" = '--offline' ]; then echo 'VersionStatus=offline'; return; fi
  response=$(curl -q -fsS --max-time 8 "https://mirrorchyan.com/api/resources/MaaYuan/latest?user_agent=maayuan-troubleshoot&channel=$channel&os=darwin&arch=$arch") || { echo 'VersionStatus=unavailable'; return; }
  field() { printf '%s' "$response" | plutil -extract "$1" raw -o - - 2>/dev/null; }
  latest=$(field data.version_name) || latest=''
  if [ "$(field code)" != 0 ] || [ "$(field data.channel)" != "$channel" ] ||
     [ "$(field data.os)" != darwin ] || [ "$(field data.arch)" != "$arch" ] ||
     [ "$(printf '%s' "$latest" | wc -l)" -ne 0 ] || ! printf '%s' "$latest" | grep -Eq "$pattern"; then
    echo 'VersionStatus=unavailable'; return
  fi
  case "$channel:$latest" in beta:*-beta*) ;; stable:*-beta*|beta:*) echo 'VersionStatus=unavailable'; return;; esac
  echo "MirrorChyan=$latest"
  awk -v a="$localver" -v b="$latest" 'BEGIN {
    sub(/^v/,"",a); sub(/^v/,"",b)
    sub(/-beta[.]?/,".",a); sub(/-beta[.]?/,".",b)
    split(a,x,/[.]/); split(b,y,/[.]/)
    for(i=1;i<=4;i++) if(x[i]+0!=y[i]+0) {
      print "VersionStatus=" (x[i]+0<y[i]+0?"update":"ahead"); exit
    }
    print "VersionStatus=current"
  }'
}
check_version "$@" || echo 'VersionStatus=unavailable'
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
