#!/bin/bash
# Make the installer on macOS. Usage: bash package.sh [FOLDER]
set -euo pipefail
umask 022
out=${1:-.}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
root=$work/root
bash build.sh "$root"
chmod 775 "$root/Applications" # as it is on every Mac
pkgbuild --analyze --root "$root" "$work/parts.plist"
# Otherwise the installer replaces a copy in another folder and leaves this one out.
plutil -replace 0.BundleIsRelocatable -bool NO "$work/parts.plist"
pkgbuild --root "$root" --component-plist "$work/parts.plist" --scripts Installer --identifier local.ux582.powergadget.pkg --version 0.1.0 --ownership recommended "$work/part.pkg"
cat > "$work/distribution.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<installer-gui-script minSpecVersion="2">
    <title>PowerGadget</title>
    <options customize="never" require-scripts="false" hostArchitectures="x86_64"/>
    <domains enable_anywhere="false" enable_currentUserHome="false" enable_localSystem="true"/>
    <volume-check><allowed-os-versions><os-version min="13.0"/></allowed-os-versions></volume-check>
    <installation-check script="check()"/>
    <script>
    function check() {
        if (system.files.fileExistsAtPath('/Applications/Intel Power Gadget/Intel Power Gadget.app') ||
            system.files.fileExistsAtPath('/Library/Extensions/EnergyDriver.kext/Contents/MacOS')) {
            my.result.type = 'Fatal';
            my.result.title = 'Intel Power Gadget is still installed';
            my.result.message = 'Uninstall it first, then open this installer again.';
            return false;
        }
        return true;
    }
    </script>
    <choices-outline><line choice="all"/></choices-outline>
    <choice id="all"><pkg-ref id="local.ux582.powergadget.pkg"/></choice>
    <pkg-ref id="local.ux582.powergadget.pkg">part.pkg</pkg-ref>
</installer-gui-script>
XML
productbuild --distribution "$work/distribution.xml" --package-path "$work" "$out/PowerGadget-0.1.0.pkg"
