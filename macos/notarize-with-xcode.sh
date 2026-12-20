#!/bin/bash
# Notarizes a signed .app through the Apple account signed in to Xcode, then staples it in place.
# Use it when no notarytool keychain profile exists: Xcode re-signs with the team's Developer ID
# (cloud-managed or from the keychain) and uploads, so no app-specific password is needed.
#
#   ./notarize-with-xcode.sh <path/to/App.app> <team-id>
set -euo pipefail

app_path="${1:?usage: notarize-with-xcode.sh <app> <team-id>}"
team_id="${2:?usage: notarize-with-xcode.sh <app> <team-id>}"
poll_seconds=15
poll_attempts=80

info_plist="$app_path/Contents/Info.plist"
read_plist() { /usr/libexec/PlistBuddy -c "Print $1" "$info_plist"; }
app_name="$(basename "$app_path" .app)"
bundle_id="$(read_plist CFBundleIdentifier)"
version="$(read_plist CFBundleShortVersionString)"
build_number="$(read_plist CFBundleVersion)"

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/xremote-notarize.XXXXXX")"
trap 'rm -rf "$work_dir"' EXIT
archive="$work_dir/$app_name.xcarchive"

# xcodebuild -exportArchive only takes an .xcarchive, so wrap the finished bundle in one by hand.
mkdir -p "$archive/Products/Applications"
ditto "$app_path" "$archive/Products/Applications/$app_name.app"
cat > "$archive/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>ApplicationProperties</key><dict>
<key>ApplicationPath</key><string>Applications/$app_name.app</string>
<key>CFBundleIdentifier</key><string>$bundle_id</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>$build_number</string>
<key>Team</key><string>$team_id</string>
</dict>
<key>ArchiveVersion</key><integer>2</integer>
<key>CreationDate</key><date>$(date -u +%Y-%m-%dT%H:%M:%SZ)</date>
<key>Name</key><string>$app_name</string>
<key>SchemeName</key><string>$app_name</string>
</dict></plist>
EOF

cat > "$work_dir/ExportOptions.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>method</key><string>developer-id</string>
<key>teamID</key><string>$team_id</string>
<key>signingStyle</key><string>automatic</string>
<key>destination</key><string>upload</string>
</dict></plist>
EOF

echo "Signing with Developer ID and uploading $app_name $version for notarization..."
if ! xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$work_dir/ExportOptions.plist" \
    -exportPath "$work_dir/upload" -allowProvisioningUpdates > "$work_dir/export.log" 2>&1; then
    tail -20 "$work_dir/export.log" >&2
    exit 1
fi

echo "Waiting for Apple notarization..."
notarized="$work_dir/notarized"
for ((attempt = 1; attempt <= poll_attempts; attempt++)); do
    if xcodebuild -exportNotarizedApp -archivePath "$archive" -exportPath "$notarized" > "$work_dir/notarized.log" 2>&1; then
        break
    fi
    if ((attempt == poll_attempts)); then
        echo "Notarization did not finish within $((poll_seconds * poll_attempts)) s." >&2
        tail -20 "$work_dir/notarized.log" >&2
        exit 1
    fi
    sleep "$poll_seconds"
done

xcrun stapler validate "$notarized/$app_name.app" >/dev/null
spctl --assess --type execute "$notarized/$app_name.app"
rm -rf "$app_path"
ditto "$notarized/$app_name.app" "$app_path"
echo "Notarized: $(codesign -dvv "$app_path" 2>&1 | grep -m1 '^Authority=')"
