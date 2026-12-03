#!/bin/bash
# Shadowrend iOS eklentisi (ShadowPay + ShadowAds) — macOS'ta derler ve godot/addons/shadow_apple/ içine koyar.
# GitHub Actions (.github/workflows/ios.yml) çağırır; elle: Xcode kurulu bir Mac'te `bash apple/build.sh`.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
W="${W:-$ROOT/apple/.work}"
OUT="$ROOT/godot/addons/shadow_apple"
MINIOS=14.0   # Godot 4.5.1, gömdüğü framework Info.plist'ine sabit "14.0" yazıyor (ITMS-90208: ikisi eşit olmalı)
mkdir -p "$W" "$OUT"
cd "$W"

# 1) godot-cpp (motorla aynı sürüm hattı) — cihaz + simülatör
[ -d godot-cpp ] || git clone -q --depth 1 --branch godot-4.5-stable https://github.com/godotengine/godot-cpp.git || \
	git clone -q --depth 1 --branch 4.5 https://github.com/godotengine/godot-cpp.git
python3 -m pip install -q scons 2>/dev/null || pip3 install -q --break-system-packages scons
NCPU="$(sysctl -n hw.ncpu)"
if ! ls godot-cpp/bin/libgodot-cpp.ios.template_release.arm64*.a 2>/dev/null | grep -qv simulator; then
	(cd godot-cpp && scons platform=ios arch=arm64 target=template_release ios_min_version=$MINIOS -j"$NCPU")
fi
if ! ls godot-cpp/bin/*x86_64*simulator*.a >/dev/null 2>&1; then
	(cd godot-cpp && scons platform=ios ios_simulator=yes arch=x86_64 target=template_release ios_min_version=$MINIOS -j"$NCPU")
fi
ls godot-cpp/bin/

# 2) Google Mobile Ads + UMP SDK
if [ ! -d sdk/GoogleMobileAds.xcframework ]; then
	curl -fsSL -o gma.zip https://dl.google.com/googleadmobadssdk/googlemobileadssdkios.zip
	rm -rf gma && mkdir gma && unzip -q gma.zip -d gma
	mkdir -p sdk
	cp -R "$(find gma -name GoogleMobileAds.xcframework -maxdepth 3 | head -1)" sdk/
	cp -R "$(find gma -name UserMessagingPlatform.xcframework -maxdepth 3 | head -1)" sdk/
fi

# 3) derle + bağla (dinamik kütüphane; Godot .xcframework içindeki dylib'i .framework'e çevirip gömer)
build_slice() {   # $1: iphoneos | iphonesimulator
	local SDKN=$1 TGT SLICE CPPLIB
	if [ "$SDKN" = iphoneos ]; then
		TGT=arm64-apple-ios$MINIOS; SLICE='ios-arm64'
		CPPLIB="$(ls godot-cpp/bin/libgodot-cpp.ios.template_release.arm64*.a | grep -v simulator | head -1)"
	else
		# Godot 4.5.1 resmi şablonunun simülatör dilimi yalnız x86_64 (Apple Silicon'da Rosetta ile çalışır)
		TGT=x86_64-apple-ios$MINIOS-simulator; SLICE='ios-*x86_64*simulator'
		CPPLIB="$(ls godot-cpp/bin/*x86_64*simulator*.a | head -1)"
	fi
	local GMA_F UMP_F SDK SWIFTLIB
	GMA_F="$(find sdk/GoogleMobileAds.xcframework -maxdepth 1 -type d -name "$SLICE" | head -1)"
	UMP_F="$(find sdk/UserMessagingPlatform.xcframework -maxdepth 1 -type d -name "$SLICE" | head -1)"
	SDK="$(xcrun --sdk $SDKN --show-sdk-path)"
	SWIFTLIB="$(dirname "$(xcrun --sdk $SDKN -f swiftc)")/../lib/swift/$SDKN"
	echo "== $SDKN: $CPPLIB · $GMA_F · $UMP_F"
	local CXX="xcrun --sdk $SDKN clang++"
	local FLAGS=(-target $TGT -isysroot "$SDK" -std=c++17 -O2 -fPIC -fobjc-arc -fmodules
		-Igodot-cpp/include -Igodot-cpp/gen/include -Igodot-cpp/gdextension -F"$GMA_F" -F"$UMP_F" -DIOS_ENABLED)
	rm -rf "obj/$SDKN" && mkdir -p "obj/$SDKN" "lib/$SDKN"
	for f in "$ROOT"/apple/src/*.mm; do
		$CXX "${FLAGS[@]}" -c "$f" -o "obj/$SDKN/$(basename "$f" .mm).o"
	done
	$CXX -dynamiclib -target $TGT -isysroot "$SDK" -fobjc-arc \
		-install_name @rpath/libshadow_apple.dylib -o "lib/$SDKN/libshadow_apple.dylib" obj/$SDKN/*.o "$CPPLIB" \
		-F"$GMA_F" -F"$UMP_F" -framework GoogleMobileAds -framework UserMessagingPlatform \
		-framework StoreKit -framework UserNotifications -framework AppTrackingTransparency -framework UIKit -framework Foundation \
		-framework WebKit -framework JavaScriptCore -framework AdSupport -framework SafariServices \
		-framework SystemConfiguration -framework CoreTelephony -framework AudioToolbox -framework AVFoundation \
		-framework CoreMedia -framework MediaPlayer -framework MessageUI -framework CFNetwork \
		-L"$SWIFTLIB" -L"$SDK/usr/lib/swift" -Wl,-rpath,/usr/lib/swift -ObjC -lz -lsqlite3
}
rm -rf lib
build_slice iphoneos
build_slice iphonesimulator

rm -rf "$OUT/ShadowApple.xcframework"
xcodebuild -create-xcframework -library lib/iphoneos/libshadow_apple.dylib \
	-library lib/iphonesimulator/libshadow_apple.dylib -output "$OUT/ShadowApple.xcframework" >/dev/null
cp "$ROOT/apple/shadow_apple.gdextension" "$OUT/"
echo "== iOS eklentisi hazır: $OUT"
ls -la "$OUT" "$OUT/ShadowApple.xcframework"/*
