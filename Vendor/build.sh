#!/usr/bin/env bash
# Builds libavif (with SVT-AV1, libaom's encoder and libyuv), libwebp and the gifski library as static arm64 libraries
# and packs them into Core/Frameworks/CEncoders.xcframework, which the Core package links as a binary target.
set -euo pipefail

LIBAVIF_TAG="v1.4.2"
LIBWEBP_TAG="v1.6.0"
GIFSKI_TAG="1.34.0"

export MACOSX_DEPLOYMENT_TARGET="15.0"
ARCH="arm64"
RUST_TARGET="aarch64-apple-darwin"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/Vendor/src"
BUILD="$ROOT/Vendor/build"
PREFIX="$BUILD/prefix"
OUTPUT="$ROOT/Core/Frameworks/CEncoders.xcframework"

for tool in cmake ninja cargo git xcodebuild; do
    command -v "$tool" >/dev/null || { echo "error: $tool is required (brew install cmake ninja, rustup)" >&2; exit 1; }
done

if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app ]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

checkout() {
    local url="$1" tag="$2" dir="$3"
    if [ -d "$dir/.git" ] && [ "$(git -C "$dir" describe --tags --exact-match 2>/dev/null)" = "$tag" ]; then
        return
    fi
    rm -rf "$dir"
    git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$tag" "$url" "$dir"
}

mkdir -p "$SRC" "$PREFIX"
checkout https://github.com/AOMediaCodec/libavif.git "$LIBAVIF_TAG" "$SRC/libavif"
checkout https://github.com/webmproject/libwebp.git "$LIBWEBP_TAG" "$SRC/libwebp"
checkout https://github.com/ImageOptim/gifski.git "$GIFSKI_TAG" "$SRC/gifski"

CMAKE_COMMON=(
    -G Ninja
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_OSX_ARCHITECTURES="$ARCH"
    -DCMAKE_OSX_DEPLOYMENT_TARGET="$MACOSX_DEPLOYMENT_TARGET"
    -DCMAKE_INSTALL_PREFIX="$PREFIX"
    -DBUILD_SHARED_LIBS=OFF
)

echo "==> libwebp $LIBWEBP_TAG"
cmake -S "$SRC/libwebp" -B "$BUILD/libwebp" "${CMAKE_COMMON[@]}" \
    -DWEBP_BUILD_ANIM_UTILS=OFF -DWEBP_BUILD_CWEBP=OFF -DWEBP_BUILD_DWEBP=OFF -DWEBP_BUILD_GIF2WEBP=OFF \
    -DWEBP_BUILD_IMG2WEBP=OFF -DWEBP_BUILD_VWEBP=OFF -DWEBP_BUILD_WEBPINFO=OFF -DWEBP_BUILD_WEBPMUX=OFF \
    -DWEBP_BUILD_EXTRAS=OFF -DWEBP_BUILD_LIBWEBPMUX=ON
cmake --build "$BUILD/libwebp"
cmake --install "$BUILD/libwebp" >/dev/null

echo "==> libavif $LIBAVIF_TAG (SVT-AV1, libaom and libyuv at the versions libavif pins)"
cmake -S "$SRC/libavif" -B "$BUILD/libavif" "${CMAKE_COMMON[@]}" \
    -DAVIF_CODEC_SVT=LOCAL -DAVIF_LIBYUV=LOCAL -DAVIF_LIBSHARPYUV=OFF \
    -DAVIF_CODEC_AOM=LOCAL -DAVIF_CODEC_AOM_DECODE=OFF -DAVIF_CODEC_AOM_ENCODE=ON -DAVIF_CODEC_DAV1D=OFF -DAVIF_CODEC_LIBGAV1=OFF -DAVIF_CODEC_RAV1E=OFF \
    -DAVIF_BUILD_APPS=OFF -DAVIF_BUILD_TESTS=OFF -DAVIF_JPEG=OFF -DAVIF_ZLIBPNG=OFF -DAVIF_LIBXML2=OFF
cmake --build "$BUILD/libavif"
cmake --install "$BUILD/libavif" >/dev/null

echo "==> gifski $GIFSKI_TAG"
cargo build --quiet --locked --release --lib --no-default-features --features gifsicle \
    --target "$RUST_TARGET" --manifest-path "$SRC/gifski/Cargo.toml" --target-dir "$BUILD/gifski"
cp "$SRC/gifski/gifski.h" "$PREFIX/include/gifski.h"

echo "==> CEncoders.xcframework"
STAGE="$BUILD/stage"
rm -rf "$STAGE" "$OUTPUT"
mkdir -p "$STAGE/include"
libtool -static -no_warning_for_no_symbols -o "$STAGE/libCEncoders.a" \
    "$PREFIX/lib/libavif.a" \
    "$PREFIX/lib/libwebpmux.a" "$PREFIX/lib/libwebp.a" "$PREFIX/lib/libsharpyuv.a" \
    "$BUILD/gifski/$RUST_TARGET/release/libgifski.a"
cp -R "$PREFIX/include/avif" "$PREFIX/include/webp" "$PREFIX/include/gifski.h" "$STAGE/include/"
cp "$ROOT/Vendor/include/module.modulemap" "$ROOT/Vendor/include/CEncoders.h" "$STAGE/include/"
xcodebuild -create-xcframework -library "$STAGE/libCEncoders.a" -headers "$STAGE/include" -output "$OUTPUT" >/dev/null

echo "Built $OUTPUT"
