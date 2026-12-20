#!/bin/bash
# Builds, signs and notarizes the macOS host, then publishes it as a GitHub release with the
# latest.json manifest the in-app updater reads. GitHub Actions on this fork cannot sign, so
# releases are made from a Mac signed in to the team's Apple account.
#
#   XCODE_NOTARIZE_TEAM=<team id> ./publish-github-release.sh [notes.md]
#   NOTARY_PROFILE=<profile>      ./publish-github-release.sh [notes.md]
set -euo pipefail
cd "$(dirname "$0")"

fail() {
    echo "Error: $*" >&2
    exit 1
}

repo=${RELEASE_REPO:-trinhhaox/tailremote}
version=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Packaging/Info.plist)
tag="v$version"
notes_file=${1:-}
[[ -z "$notes_file" || -f "$notes_file" ]] || fail "notes file $notes_file not found"
[[ -z "$(git status --porcelain)" ]] || fail "commit your changes first: the release is tagged at HEAD"
git fetch -q origin
[[ "$(git rev-parse HEAD)" == "$(git rev-parse '@{upstream}')" ]] || fail "push HEAD first: the release tag must point at a pushed commit"
if gh release view "$tag" -R "$repo" >/dev/null 2>&1; then
    fail "$repo already has $tag; raise CFBundleShortVersionString in Packaging/Info.plist"
fi

# Building through SwiftPM can drop the lock file; keep the committed one.
cp Package.resolved "$TMPDIR/xremote-Package.resolved"
trap 'cp "$TMPDIR/xremote-Package.resolved" Package.resolved' EXIT
./release.sh

out="$PWD/dist/github-$version"
rm -rf "$out"
mkdir -p "$out"
for ext in zip dmg tar.xz; do
    file="dist/Xremote-$version-arm64.$ext"
    [[ -f "$file" ]] || continue
    cp "$file" "$out/"
    cp "$file" "$out/Xremote-arm64.$ext"
done
(cd "$out" && shasum -a 256 Xremote-* > SHA256SUMS.txt)

if [[ -z "$notes_file" ]]; then
    notes_file="$out/notes.md"
    printf 'Xremote %s\n' "$version" > "$notes_file"
fi
node ../scripts/generate-latest-json.mjs --version "$version" --tag "$tag" --repo "$repo" \
    --artifacts-dir "$out" --output "$out/latest.json" --notes-file "$notes_file"

gh release create "$tag" "$out"/Xremote-* "$out/SHA256SUMS.txt" "$out/latest.json" -R "$repo" \
    --target "$(git rev-parse HEAD)" --title "Xremote $tag" --notes-file "$notes_file" --latest
echo "Published https://github.com/$repo/releases/tag/$tag"
