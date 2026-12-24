#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ -z "${SIGN_IDENTITY:-}" || -z "${NOTARY_PROFILE:-}" ]]; then
    echo "Set SIGN_IDENTITY and NOTARY_PROFILE. See README.md." >&2
    exit 1
fi

./scripts/swiftpm.sh test
ARCHS="arm64 x86_64" ./scripts/build-app.sh
image="$(./scripts/make-dmg.sh)"
codesign --force --timestamp --sign "$SIGN_IDENTITY" "$image"
xcrun notarytool submit "$image" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$image"
xcrun stapler validate "$image"
echo "Ready to publish: $image"
