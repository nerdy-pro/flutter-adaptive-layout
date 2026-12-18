#!/usr/bin/env bash
set -euo pipefail

# Flutter migrates the example's Xcode project on build. Use a disposable
# copy including local edits so profiling never rewrites the checkout.
cd "$(dirname "$0")/../.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git ls-files --cached --others --exclude-standard -z -- \
  lib pubspec.yaml example/{.metadata,.gitignore,pubspec.yaml,benchmark,lib,macos} |
  tar -cf - --null -T - | tar -xf - -C "$work"

cd "$work/example"
# Xcode 27 requires a deployment target of at least macOS 12.
echo 'MACOSX_DEPLOYMENT_TARGET = 12.0' > "$work/profile.xcconfig"
XCODE_XCCONFIG_FILE="$work/profile.xcconfig" \
  flutter build macos --profile --target benchmark/main.dart >&2

# Drop the VM service banner. With pipefail a failed run still exits nonzero.
app=flutter_adaptive_layout_example
"build/macos/Build/Products/Profile/$app.app/Contents/MacOS/$app" |
  sed -n '/^scenario,frames,/,$p'
