#!/bin/bash
# Shadowrend iOS eklentisi (ShadowPay + ShadowAds) — macOS'ta derler ve godot/addons/shadow_apple/ içine koyar.
# GitHub Actions (.github/workflows/ios.yml) çağırır; elle: Xcode kurulu bir Mac'te `bash apple/build.sh`.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
W="${W:-$ROOT/apple/.work}"
OUT="$ROOT/godot/addons/shadow_apple"
MINIOS=15.0
mkdir -p "$W" "$OUT"
cd "$W"

# 1) godot-cpp (motorla aynı sürüm hattı)
if [ ! -f godot-cpp/bin/libgodot-cpp.ios.template_release.arm64.a ]; then
	[ -d godot-cpp ] || git clone -q --depth 1 --branch godot-4.5-stable https://github.com/godotengine/godot-cpp.git || \
		git clone -q --depth 1 --branch 4.5 https://github.com/godotengine/godot-cpp.git
	python3 -m pip install -q scons 2>/dev/null || pip3 install -q --break-system-packages scons
	(cd godot-cpp && scons platform=ios arch=arm64 target=template_release ios_min_version=$MINIOS -j"$(sysctl -n hw.ncpu)")
fi
CPPLIB="$(ls godot-cpp/bin/libgodot-cpp.ios.template_release.arm64*.a | head -1)"

# 2) Google Mobile Ads + UMP SDK
if [ ! -d sdk/GoogleMobileAds.xcframework ]; then
	curl -fsSL -o gma.zip https://dl.google.com/googleadmobadssdk/googlemobileadssdkios.zip
	rm -rf gma && mkdir gma && unzip -q gma.zip -d gma
	mkdir -p sdk
	cp -R "$(find gma -name GoogleMobileAds.xcframework -maxdepth 3 | head -1)" sdk/
	cp -R "$(find gma -name UserMessagingPlatform.xcframework -maxdepth 3 | head -1)" sdk/
fi
GMA_F="$(find sdk/GoogleMobileAds.xcframework -maxdepth 1 -type d -name 'ios-arm64' | head -1)"
UMP_F="$(find sdk/UserMessagingPlatform.xcframework -maxdepth 1 -type d -name 'ios-arm64' | head -1)"
echo "GMA: $GMA_F  UMP: $UMP_F"

# 3) derle + bağla (dinamik kütüphane; Godot .xcframework içindeki dylib'i .framework'e çevirip gömer)
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
SWIFTLIB="$(dirname "$(xcrun --sdk iphoneos -f swiftc)")/../lib/swift/iphoneos"
CXX="xcrun --sdk iphoneos clang++"
FLAGS=(-arch arm64 -isysroot "$SDK" -miphoneos-version-min=$MINIOS -std=c++17 -O2 -fPIC -fobjc-arc -fmodules
	-Igodot-cpp/include -Igodot-cpp/gen/include -Igodot-cpp/gdextension -F"$GMA_F" -F"$UMP_F" -DIOS_ENABLED)
rm -rf obj && mkdir obj
for f in "$ROOT"/apple/src/*.mm; do
	$CXX "${FLAGS[@]}" -c "$f" -o "obj/$(basename "$f" .mm).o"
done
rm -rf lib && mkdir lib
$CXX -dynamiclib -arch arm64 -isysroot "$SDK" -miphoneos-version-min=$MINIOS -fobjc-arc \
	-install_name @rpath/libshadow_apple.dylib -o lib/libshadow_apple.dylib obj/*.o "$CPPLIB" \
	-F"$GMA_F" -F"$UMP_F" -framework GoogleMobileAds -framework UserMessagingPlatform \
	-framework StoreKit -framework AppTrackingTransparency -framework UIKit -framework Foundation \
	-framework WebKit -framework JavaScriptCore -framework AdSupport -framework SafariServices \
	-framework SystemConfiguration -framework CoreTelephony -framework AudioToolbox -framework AVFoundation \
	-framework CoreMedia -framework MediaPlayer -framework MessageUI -framework CFNetwork \
	-L"$SWIFTLIB" -L"$SDK/usr/lib/swift" -Wl,-rpath,/usr/lib/swift -ObjC -lc++ -lz -lsqlite3

rm -rf "$OUT/ShadowApple.xcframework"
xcodebuild -create-xcframework -library lib/libshadow_apple.dylib -output "$OUT/ShadowApple.xcframework" >/dev/null
cp "$ROOT/apple/shadow_apple.gdextension" "$OUT/"
echo "== iOS eklentisi hazır: $OUT"
ls -la "$OUT" "$OUT/ShadowApple.xcframework"/*
