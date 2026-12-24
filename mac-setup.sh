#!/bin/bash
# SoundCloud Clone — one-shot Mac setup & build.
# Usage:  bash mac-setup.sh
set -e

REPO_URL="https://github.com/Jackmkendall/soundcloud-clone.git"
DIR="soundcloud-clone"

echo "==> Checking Xcode..."
if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "Xcode not found. Install it from the App Store (search \"Xcode\"), then run this again."
  exit 1
fi

echo "==> Checking git..."
if ! command -v git >/dev/null 2>&1; then
  echo "git not found. A system prompt should appear to install the command line tools - accept it, then run this again."
  exit 1
fi

echo "==> Checking XcodeGen..."
if ! command -v xcodegen >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    echo "Installing XcodeGen with Homebrew..."
    brew install xcodegen
  else
    echo "Homebrew not found. Install it from https://brew.sh, then run this again."
    exit 1
  fi
fi

echo "==> Getting the app source..."
if [ -d "$DIR" ]; then
  (cd "$DIR" && git pull)
else
  git clone "$REPO_URL"
fi
cd "$DIR"

echo "==> Generating the Xcode project..."
xcodegen generate

echo "==> Opening Xcode..."
open SoundCloudClone.xcodeproj

cat <<'EOF'

============================================================
 All set. Now finish in Xcode:
  1. Click the "SoundCloudClone" target (left sidebar).
  2. Open "Signing & Capabilities".
  3. Under Signing, select your Apple ID (add one if asked).
  4. Plug in your iPhone by USB and pick it as the run target.
  5. Press Run (the triangle/play button). The app installs
     straight to your phone.
  6. On the phone: Settings -> General -> VPN & Device
     Management -> Trust your Apple ID.

 After 7 days the app needs a re-sign: just plug in and press
 Run again — or install SideStore to auto-renew over Wi-Fi.
============================================================
EOF