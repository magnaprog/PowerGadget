#!/bin/bash
# Put our library and PowerLog in the place of Intel Power Gadget. Run with sudo on the laptop.
# It needs the ProcessorReadings driver. Uninstall Intel Power Gadget first.
set -euo pipefail
cd "$(dirname "$0")"
framework=/Library/Frameworks/IntelPowerGadget.framework
driver=/Library/Extensions/EnergyDriver.kext/Contents
folder="/Applications/Intel Power Gadget"
if [ -e "$driver/MacOS" ] || [ -e "$folder/Intel Power Gadget.app" ]; then
  echo "Intel Power Gadget is still installed"
  exit 1
fi
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
bash build.sh "$build"
rm -rf "$framework"
mv "$build$framework" "$framework"
mkdir -p "$folder"
mv "$build$folder/PowerLog" "$folder/PowerLog"
bash Installer/postinstall
