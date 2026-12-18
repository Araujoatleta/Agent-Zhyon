#!/usr/bin/env bash
# Hermes inside the iPhone app (README.md): what the IPA carries for it, built on macOS with Xcode, Rust and
# Python 3.14, before `xcodegen --spec project-hermes.yml`:
#   build/support/Python.xcframework   CPython 3.14 for iOS (BeeWare's Python-Apple-support, the build CPython's docs
#                                      point to)
#   build/app                          Hermes at the commit the computer installs, its iOS stand-ins and the host
#   build/app_packages                 its packages: pure Python, iOS wheels, and pydantic-core and jiter built here
#                                      for arm64 iOS (they publish no iOS wheel)
#   build/powers                       AXYON's superpowers: the computer's engine as a static library for the app
#   build/llama/llama.xcframework      llama.cpp, the local brain's engine (the iPhone's build only)
# Every .py is compiled to bytecode that never goes stale (the bundle is signed: nothing is written in it).
# IOS_SDK=iphonesimulator builds the same for the Simulator (CI's test of Hermes inside iOS, tests/simulator.sh).
set -euo pipefail
cd "$(dirname "$0")"
HERE="$(pwd)"
OUT="$HERE/build"
PYTHON="${PYTHON:-python3.14}"
# The Hermes Agent commit the computer installs (windows/src-tauri/src/hermes_setup.rs).
HERMES_COMMIT="$(sed -n 's/^pub const COMMIT: &str = "\([0-9a-f]\{40\}\)";$/\1/p' "$HERE/../../windows/src-tauri/src/hermes_setup.rs")"
IOS_TARGET=13.0
PYDANTIC_CORE=2.46.4
JITER=0.16.0
# llama.cpp's release the local brain is written against (Swift/AXYONLocalBrain.swift, its include/llama.h).
LLAMA_TAG=b12290
IOS_SDK="${IOS_SDK:-iphoneos}"
case "$IOS_SDK" in
    iphoneos)
        SLICE_NAME=ios-arm64 RUST_TARGET=aarch64-apple-ios WHEEL_PLATFORM=ios_13_0_arm64_iphoneos VT_PLATFORM=IOS ;;
    iphonesimulator)
        SLICE_NAME=ios-arm64_x86_64-simulator RUST_TARGET=aarch64-apple-ios-sim
        WHEEL_PLATFORM=ios_13_0_arm64_iphonesimulator VT_PLATFORM=IOSSIMULATOR ;;
    *) echo "IOS_SDK is iphoneos or iphonesimulator"; exit 1 ;;
esac

test -n "$HERMES_COMMIT" || { echo "Hermes' commit not found in hermes_setup.rs"; exit 1; }
"$PYTHON" -c 'import sys; assert sys.version_info[:2] == (3, 14), sys.version' || { echo "$PYTHON is not Python 3.14"; exit 1; }
mkdir -p "$OUT"
# A Python of this build's own for pip (a system or Homebrew Python refuses installs, PEP 668).
if [ ! -x "$OUT/venv/bin/python" ]; then "$PYTHON" -m venv "$OUT/venv"; fi
PYTHON="$OUT/venv/bin/python"

step() { echo; echo "── $* ──"; }

step "Offline Linux desktop"
"$PYTHON" "$HERE/Linux/package.py"

# ── CPython for iOS ──────────────────────────────────────────────────────────
step "Python 3.14 for iOS"
XCF="$OUT/support/Python.xcframework"
if [ ! -d "$XCF" ]; then
    rm -rf "$OUT/support" && mkdir -p "$OUT/support"
    AUTH=()
    if [ -n "${GITHUB_TOKEN:-}" ]; then AUTH=(-H "Authorization: Bearer $GITHUB_TOKEN"); fi
    URL="$(curl -fsSL "${AUTH[@]}" "https://api.github.com/repos/beeware/Python-Apple-support/releases?per_page=50" | "$PYTHON" -c '
import json, sys
for release in json.load(sys.stdin):
    if release.get("draft") or not release["tag_name"].startswith("3.14-"):
        continue
    for asset in release["assets"]:
        name = asset["name"]
        if name.startswith("Python-3.14-iOS-support.") and name.endswith(".tar.gz"):
            print(asset["browser_download_url"])
            sys.exit()
sys.exit("no Python 3.14 iOS support package among the releases")
')"
    echo "$URL"
    curl -fsSL "$URL" -o "$OUT/support.tar.gz"
    tar -xzf "$OUT/support.tar.gz" -C "$OUT/support"
    rm "$OUT/support.tar.gz"
fi
SLICE="$XCF/$SLICE_NAME"
test -d "$SLICE/Python.framework" || { echo "no $SLICE_NAME slice in the XCframework"; ls -R "$XCF" | head -50; exit 1; }
SYSCONFIG="$(find "$XCF" -name "_sysconfigdata__ios_arm64-$IOS_SDK.py" | head -1)"
EXT_SUFFIX="$("$PYTHON" -c "import runpy, sys; print(runpy.run_path(sys.argv[1])['build_time_vars']['EXT_SUFFIX'])" "$SYSCONFIG")"
echo "XCframework at $XCF, extension modules end in $EXT_SUFFIX"

# ── Hermes and the host ──────────────────────────────────────────────────────
step "Hermes Agent at $HERMES_COMMIT"
SRC="$OUT/hermes-src"
if [ ! -d "$SRC/.git" ]; then
    git init -q "$SRC"
    git -C "$SRC" remote add origin https://github.com/NousResearch/hermes-agent
fi
git -C "$SRC" fetch -q --depth 1 origin "$HERMES_COMMIT"
git -C "$SRC" checkout -q --force FETCH_HEAD
APP="$OUT/app"
rm -rf "$APP" && mkdir -p "$APP"
# Hermes' own Python and what it reads at run time; its tests, website, apps and tooling stay out.
for dir in acp_adapter agent cron gateway hermes_cli hermes_platform locales plugin-catalog plugins pm providers skills tools; do
    rsync -a --exclude '__pycache__' --exclude 'tests' --exclude '*.pyc' "$SRC/$dir" "$APP/"
done
cp "$SRC"/*.py "$SRC/pyproject.toml" "$SRC/SOUL.md" "$SRC/cli-config.yaml.example" "$SRC/LICENSE" "$APP/"
rsync -a --exclude '__pycache__' "$HERE/app/axyon_hermes" "$APP/"
rsync -a --exclude '__pycache__' "$HERE/shims/" "$APP/"

# ── Packages ─────────────────────────────────────────────────────────────────
step "Packages"
PKG="$OUT/app_packages"
rm -rf "$PKG" && mkdir -p "$PKG"
"$PYTHON" -m pip install -q --disable-pip-version-check --no-compile --target "$PKG" --no-deps \
    --only-binary=:all: --platform any --implementation py --abi none --python-version 3.14 \
    -r "$HERE/requirements-pure.txt"
"$PYTHON" -m pip install -q --disable-pip-version-check --no-compile --target "$PKG" --no-deps \
    --only-binary=:all: --platform "$WHEEL_PLATFORM" --implementation cp --abi cp314 --python-version 3.14 \
    -r "$HERE/requirements-ios-wheels.txt"

step "pydantic-core $PYDANTIC_CORE and jiter $JITER for $RUST_TARGET"
rustup target add "$RUST_TARGET" >/dev/null
RUST="$OUT/rust"
mkdir -p "$RUST"
cat > "$RUST/pyo3.cfg" <<CFG
implementation=CPython
version=3.14
shared=true
abi3=false
lib_name=python3.14
lib_dir=$SLICE
pointer_width=64
build_flags=
suppress_build_script_link_lines=true
CFG
export PYO3_CONFIG_FILE="$RUST/pyo3.cfg"
export IPHONEOS_DEPLOYMENT_TARGET="$IOS_TARGET"
# One target folder for both, which CI keeps between runs.
export CARGO_TARGET_DIR="$RUST/target"
BUILT="$CARGO_TARGET_DIR/$RUST_TARGET/release"
# Linked against Python.framework, which the app embeds, rather than left to look its symbols up at load.
RUSTFLAGS_VAR="CARGO_TARGET_$(echo "$RUST_TARGET" | tr 'a-z-' 'A-Z_')_RUSTFLAGS"
export "$RUSTFLAGS_VAR=-C link-arg=-F$SLICE -C link-arg=-framework -C link-arg=Python"

sdist() {  # name version → the unpacked sdist's folder
    local name=$1 version=$2
    local url
    url="$(curl -fsSL "https://pypi.org/pypi/$name/$version/json" | "$PYTHON" -c '
import json, sys
print(next(u["url"] for u in json.load(sys.stdin)["urls"] if u["packagetype"] == "sdist"))')"
    curl -fsSL "$url" -o "$RUST/$name.tar.gz"
    tar -xzf "$RUST/$name.tar.gz" -C "$RUST"
    echo "$RUST/$(tar -tzf "$RUST/$name.tar.gz" | head -1 | cut -d/ -f1)"
}

dist_info() {  # package version → a minimal .dist-info, so importlib.metadata finds it
    local name=$1 version=$2
    local dir="$PKG/${name}-${version}.dist-info"
    mkdir -p "$dir"
    printf 'Metadata-Version: 2.1\nName: %s\nVersion: %s\n' "$name" "$version" > "$dir/METADATA"
    : > "$dir/RECORD"
    echo "built-for-ios" > "$dir/INSTALLER"
}

PC="$(sdist pydantic-core "$PYDANTIC_CORE")"
(cd "$PC" && cargo build --release --locked --target "$RUST_TARGET" --lib)
mkdir -p "$PKG/pydantic_core"
cp "$PC"/python/pydantic_core/*.py "$PC"/python/pydantic_core/*.pyi "$PC"/python/pydantic_core/py.typed "$PKG/pydantic_core/"
cp "$BUILT/lib_pydantic_core.dylib" "$PKG/pydantic_core/_pydantic_core$EXT_SUFFIX"
dist_info pydantic_core "$PYDANTIC_CORE"

JT="$(sdist jiter "$JITER")"
(cd "$JT" && cargo build --release --locked --target "$RUST_TARGET" -p jiter-python)
mkdir -p "$PKG/jiter"
cat > "$PKG/jiter/__init__.py" <<'PY'
from .jiter import *

__doc__ = jiter.__doc__
if hasattr(jiter, "__all__"):
    __all__ = jiter.__all__
PY
cp "$JT/crates/jiter-python/jiter.pyi" "$PKG/jiter/__init__.pyi"
touch "$PKG/jiter/py.typed"
cp "$BUILT/libjiter_python.dylib" "$PKG/jiter/jiter$EXT_SUFFIX"
dist_info jiter "$JITER"

# ── AXYON's superpowers ──────────────────────────────────────────────────────
# The computer's own engine (windows/powers) behind two C functions (windows/powers-ffi), a static library the app
# links in (project-hermes.yml), and the tools the computer gives Hermes, which powers.py reads.
step "AXYON's superpowers for $RUST_TARGET"
WIN="$HERE/../../windows"
# Machine code throughout, symbols kept: the workspace's release profile links its programs with LTO, which for a
# crate that is also an rlib (for its tests) leaves LLVM bitcode in the archive, which Xcode's linker cannot read; the
# app's own linker drops what it does not use.
(cd "$WIN" && CARGO_PROFILE_RELEASE_LTO=false CARGO_PROFILE_RELEASE_STRIP=false \
    cargo build --release --locked --target "$RUST_TARGET" -p coucou-powers-ffi)
mkdir -p "$OUT/powers"
cp "$BUILT/libcoucou_powers_ffi.a" "$OUT/powers/"
# nm's own status is left out: it may stop on a member that is not an object and still list the others.
symbols="$(nm -g "$OUT/powers/libcoucou_powers_ffi.a" 2>/dev/null || true)"
grep -E "^[0-9a-f]+ T _axyon_powers_(call|watch|free)$" <<<"$symbols" \
    || { echo "axyon_powers_call is not in libcoucou_powers_ffi.a as machine code:"; grep axyon_powers <<<"$symbols" | head; exit 1; }
cp "$WIN/hook/src/house_tools.json" "$APP/axyon_hermes/house_tools.json"
ls -l "$OUT/powers/libcoucou_powers_ffi.a"

# ── The local brain ──────────────────────────────────────────────────────────
# llama.cpp as the XCframework its releases publish (its own build-xcframework.sh), the one dependency the local brain
# cannot do without: the engine that runs a downloaded model on the iPhone's graphics processor. The iPhone's build
# only: a release has no Simulator slice, and the Simulator's build compiles without it.
if [ "$IOS_SDK" = iphoneos ]; then
    step "llama.cpp $LLAMA_TAG"
    LLAMA="$OUT/llama"
    LLAMA_FW="$LLAMA/llama.xcframework/ios-arm64/llama.framework"
    if [ ! -f "$LLAMA_FW/llama" ] || [ "$(cat "$LLAMA/tag" 2>/dev/null)" != "$LLAMA_TAG" ]; then
        rm -rf "$LLAMA" && mkdir -p "$LLAMA"
        if curl -fsSL "https://github.com/ggml-org/llama.cpp/releases/download/$LLAMA_TAG/llama-$LLAMA_TAG-xcframework.zip" -o "$LLAMA/llama.zip"; then
            unzip -q "$LLAMA/llama.zip" -d "$LLAMA/unpacked"
            mv "$(find "$LLAMA/unpacked" -maxdepth 3 -name llama.xcframework | head -1)" "$LLAMA/llama.xcframework"
            rm -rf "$LLAMA/llama.zip" "$LLAMA/unpacked"
        else
            # No XCframework published for this release: built from its source, for the iPhone alone.
            echo "no published XCframework for $LLAMA_TAG: building it"
            rm -f "$LLAMA/llama.zip"
            git clone -q --depth 1 --branch "$LLAMA_TAG" https://github.com/ggml-org/llama.cpp "$LLAMA/src"
            (cd "$LLAMA/src" && ./build-xcframework.sh ios-device)
            mv "$LLAMA/src/build-apple/llama.xcframework" "$LLAMA/llama.xcframework"
            rm -rf "$LLAMA/src"
        fi
        echo "$LLAMA_TAG" > "$LLAMA/tag"
    fi
    test -f "$LLAMA_FW/llama" && test -f "$LLAMA_FW/Headers/llama.h" && test -f "$LLAMA_FW/Modules/module.modulemap" \
        || { echo "llama.xcframework has no ios-arm64 framework with its headers:"; ls -R "$LLAMA/llama.xcframework" | head -60; exit 1; }
    platform="$(xcrun vtool -show-build "$LLAMA_FW/llama" 2>/dev/null | awk '/platform/ {print $2; exit}')"
    test "$platform" = IOS || { echo "llama.framework is built for '$platform', not for iOS"; exit 1; }
    # The calls the local brain makes are the ones this header declares.
    for call in llama_model_load_from_file llama_init_from_model llama_chat_apply_template llama_memory_seq_rm \
        llama_sampler_init_penalties llama_vocab_n_tokens llama_vocab_is_eog; do
        grep -q "$call" "$LLAMA_FW/Headers/llama.h" || { echo "llama.h has no $call"; exit 1; }
    done
    du -sh "$LLAMA_FW"
fi

# ── Checks ───────────────────────────────────────────────────────────────────
step "Every compiled module is arm64 $VT_PLATFORM"
bad=0
while IFS= read -r so; do
    platform="$(xcrun vtool -show-build "$so" 2>/dev/null | awk '/platform/ {print $2; exit}')"
    arch="$(lipo -archs "$so" 2>/dev/null || true)"
    if [ "$platform" != "$VT_PLATFORM" ] || [[ " $arch " != *" arm64 "* ]]; then
        echo "  ✗ $so: platform '$platform', arch '$arch'"
        bad=1
    fi
done < <(find "$PKG" "$APP" -name '*.so')
test "$bad" = 0 || exit 1
find "$PKG" -name '*.so' | sed "s|$OUT/||" | sort

step "Bytecode"
"$PYTHON" -m compileall -q -j 0 --invalidation-mode unchecked-hash "$APP" "$PKG" >/dev/null || true
du -sh "$XCF" "$APP" "$PKG"
echo "Hermes for iOS ready in $OUT"
