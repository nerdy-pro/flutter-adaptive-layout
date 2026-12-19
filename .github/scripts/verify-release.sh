#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "::error::$*" >&2
  exit 1
}

retry() {
  local attempt
  # Allow the package index's two-minute cache to expire after publication.
  for attempt in {1..11}; do
    if "$@"; then return 0; fi
    (( attempt < 11 )) || return 1
    echo "Waiting for $tag on pub.dev. Retrying in 15 seconds (attempt $attempt of 11)."
    sleep 15
  done
}

fetch_version() {
  # Use the same index as flutter pub get. HTTP 200 can still omit a new version.
  curl -fsSL --proto '=https' --max-time 20 -H 'Accept: application/vnd.pub.v2+json' \
    "$PUB_HOSTED_URL/api/packages/flutter_adaptive_layout" --output "$work/index.json" &&
    jq -e --arg version "$version" '.versions[] | select(.version == $version)' \
      "$work/index.json" > "$work/version.json"
}

[[ $# == 1 && $1 =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] ||
  fail "Supply one release tag of the form vX.Y.Z."
tag=$1
version=${tag#v}
commit=$(git rev-parse --verify "refs/tags/$tag^{commit}") ||
  fail "Release tag $tag is missing from this checkout."
if [[ -n ${EXPECTED_COMMIT:-} && $commit != "$EXPECTED_COMMIT" ]]; then
  fail "Expected $tag at $EXPECTED_COMMIT, found $commit."
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/tag" "$work/archive"
echo "Checking $tag at $commit"
git archive "$commit" | tar -xf - -C "$work/tag"
[[ $(yq -r '.name' "$work/tag/pubspec.yaml") == flutter_adaptive_layout &&
   $(yq -r '.version' "$work/tag/pubspec.yaml") == "$version" ]] ||
  fail "The package name or version in pubspec.yaml does not match flutter_adaptive_layout $tag."

export PUB_HOSTED_URL=https://pub.dev
retry fetch_version || fail "Could not find flutter_adaptive_layout $version in the pub.dev index."
archive=$(jq -er '.archive_url | select(startswith("https://pub.dev/"))' "$work/version.json") ||
  fail "Invalid pub.dev archive URL for $tag."
expected=$(jq -er --arg version "$version" '
  select(.pubspec.name == "flutter_adaptive_layout" and .pubspec.version == $version)
  | .archive_sha256 | select(test("^[0-9a-f]{64}$"))
' "$work/version.json") || fail "Invalid pub.dev metadata for $tag."

retry curl -fsSL --proto '=https' --max-time 20 --output "$work/package.tar.gz" "$archive" ||
  fail "Could not download the archive for $tag from pub.dev."
actual=$(shasum -a 256 "$work/package.tar.gz" | cut -d ' ' -f 1)
[[ $actual == "$expected" ]] ||
  fail "Archive checksum mismatch for $tag. Expected $expected, got $actual."
tar -xzf "$work/package.tar.gz" -C "$work/archive"
for path in pubspec.yaml README.md CHANGELOG.md LICENSE lib img; do
  diff -qr "$work/tag/$path" "$work/archive/$path" ||
    fail "Published $path differs from $tag."
done
echo "Archive contents match $tag (SHA-256 $expected)."

# Keep the example outside the package so it can only use the hosted release.
mv "$work/tag/example" "$work/example"
cd "$work/example"
export PUB_CACHE="$work/pub-cache"
RELEASE_VERSION="$version" yq -i '.dependencies.flutter_adaptive_layout = strenv(RELEASE_VERSION)' pubspec.yaml
flutter pub get
resolved=$(yq -r '.packages.flutter_adaptive_layout |
  [.source, .description.url, .description.name, .version, .description.sha256] | join(" ")' pubspec.lock)
[[ $resolved == "hosted $PUB_HOSTED_URL flutter_adaptive_layout $version $expected" ]] ||
  fail "Expected the hosted flutter_adaptive_layout $version with checksum $expected. Resolved $resolved."

flutter analyze --no-pub lib test
flutter test --no-pub
echo "Verified flutter_adaptive_layout $version from pub.dev."
