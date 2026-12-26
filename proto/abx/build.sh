#!/bin/sh
set -e
cd "$(dirname "$0")"
mkdir -p bin "${TMPDIR:-/tmp}/mc"
swiftc -O -swift-version 5 -module-cache-path "${TMPDIR:-/tmp}/mc" -o bin/abx *.swift -framework AppKit -framework QuartzCore
