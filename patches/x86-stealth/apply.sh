#!/bin/sh
# Apply x86-only stealth patches to the frida submodules.
#
# Each patch renames a small set of well-known Frida fingerprint
# strings (thread names, prgname, default ports, inject name) and
# is gated by HAVE_I386 so the change only takes effect when
# building for x86 / x86_64. Other architectures keep the upstream
# behaviour bit for bit.
#
# Run from the repository root, after `git submodule update --init`.

set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
PATCH_DIR="$ROOT/patches/x86-stealth"

apply_patch() {
    sub=$1
    patch=$2
    target="$ROOT/subprojects/$sub"

    if [ ! -d "$target/.git" ] && [ ! -f "$target/.git" ]; then
        echo "skip $sub (submodule not initialised)"
        return
    fi

    if git -C "$target" apply --check --reverse "$PATCH_DIR/$patch" >/dev/null 2>&1; then
        echo "ok   $sub already patched"
        return
    fi

    git -C "$target" apply --whitespace=nowarn "$PATCH_DIR/$patch"
    echo "ok   $sub patched"
}

apply_patch frida-core frida-core.patch
apply_patch frida-gum  frida-gum.patch
