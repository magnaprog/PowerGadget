#!/bin/bash
# Build the framework and PowerLog on macOS. Usage: bash build.sh FOLDER. Both go to their usual places below it.
set -euo pipefail
umask 022
mkdir -p "${1:?}"
root=$(cd "$1" && pwd -P)
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
framework=/Library/Frameworks/IntelPowerGadget.framework
new=$root$framework
flags=(-O2 -Wall -Wextra -Werror -mmacosx-version-min=13.0)
tool="$root/Applications/Intel Power Gadget/PowerLog"
mkdir -p "$(dirname "$tool")" "$new/Versions/A/Resources" "$new/Versions/A/Headers"
install -m 644 Headers/*.h "$new/Versions/A/Headers/"
ln -s A "$new/Versions/Current"
for name in Headers Resources IntelPowerGadget; do ln -s "Versions/Current/$name" "$new/$name"; done
clang "${flags[@]}" -c -o "$work/c.o" PowerGadget.c
clang++ "${flags[@]}" -std=c++17 -c -o "$work/cpp.o" IntelPowerGadgetLib.cpp
clang "${flags[@]}" -dynamiclib -install_name "$framework/Versions/A/IntelPowerGadget" -current_version 1 -compatibility_version 1 \
  -o "$new/Versions/A/IntelPowerGadget" "$work/c.o" "$work/cpp.o" -framework IOKit -framework CoreFoundation
clang "${flags[@]}" -o "$tool" PowerLog.c "$new/Versions/A/IntelPowerGadget"
# Programs look for the name and the version of Intel's last one. Ours is 0.1.0.
info=$new/Versions/A/Resources/Info.plist
plutil -create xml1 "$info"
while read -r key value; do plutil -insert "$key" -string "$value" "$info"; done <<'KEYS'
CFBundleExecutable IntelPowerGadget
CFBundleGetInfoString PowerGadget 0.1.0, works like Intel Power Gadget 3.7.0, not made by Intel
CFBundleIdentifier com.intel.framework.PowerGadget
CFBundleInfoDictionaryVersion 6.0
CFBundleName IntelPowerGadget
CFBundlePackageType FMWK
NSHumanReadableCopyright Copyright (c) 2026 Kevin Lee.
CFBundleShortVersionString 3.7.0
CFBundleVersion 3.7.0
KEYS
codesign -s - "$new/Versions/A" "$tool"
