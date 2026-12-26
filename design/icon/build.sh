#!/bin/bash
set -e
cd "$(dirname "$0")"
mkdir -p bin out
swiftc -O -module-cache-path "$TMPDIR/mc" -o bin/icon *.swift
./bin/icon "$@"
