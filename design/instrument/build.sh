#!/bin/zsh
# Compiles the mockup renderer. Run ./bin/mock out afterwards to write the PNGs.
set -e
cd "$(dirname "$0")"
mkdir -p bin out
swiftc -O -module-cache-path "$TMPDIR/mc" -o bin/mock *.swift
