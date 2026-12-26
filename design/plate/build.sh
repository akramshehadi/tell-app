#!/bin/zsh
set -e
cd "$(dirname "$0")"
mkdir -p bin out "${TMPDIR:-/tmp}/mc"
swiftc -O -module-cache-path "${TMPDIR:-/tmp}/mc" -o bin/mock *.swift
echo "built bin/mock"
