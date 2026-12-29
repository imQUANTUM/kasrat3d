#!/bin/sh
# Mac par ek baar chalao: 3D exercises (kareeb 300 MB) vendor/ folder me aa jati hain.
set -e
cd "$(dirname "$0")"
dir=vendor/talktofit-3d-exercises
mkdir -p "$dir"
git -C "$dir" init -q
git -C "$dir" fetch -q --depth 1 https://github.com/cihataykas/talktofit-3d-exercises 61230a8e997d0199d31db7978fc77ba22f13c1dd
git -C "$dir" checkout -q FETCH_HEAD
echo "Ready. Open Kasrat3D.xcodeproj and press Run."
