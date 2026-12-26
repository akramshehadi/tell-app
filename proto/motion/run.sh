#!/bin/bash
# Builds gen, measure and report, renders the clips, measures them and prints truth versus recovered.
# H.264 encode/decode goes through VideoToolbox, which the Claude Code shell sandbox blocks; run this unsandboxed.
set -eu
cd "$(dirname "$0")"
mkdir -p bin out
MC="${TMPDIR:-/tmp}/motion-mc"
mkdir -p "$MC"
for tool in gen measure report; do
    swiftc -O -swift-version 5 -module-cache-path "$MC" "$tool.swift" -o "bin/$tool" 2>&1 | grep -E "error" -A3 || true
    [ -x "bin/$tool" ] || { echo "build of $tool failed" >&2; exit 1; }
done

: > out/manifest.txt

# Probe lines (video pixel coordinates, pixel centres at integers, origin top left):
#   slide:   x=300 from y=1299.5 (the bottom frame edge, where the sheet enters) up to y=100.
#            Starting on the frame edge makes "sheet not yet visible" equal to the line origin.
#            y=100 leaves room above the y=400 rest position for overshoot.
#   scale:   x=300 from y=400 to y=900, crossing the whole square (edges span y=461..839).
#   fade:    x=300 from y=480 to y=820, inside the panel (panel spans y=470..830).
clip() {
    local id=$1 kind=$2 mode=$3 line=$4 genargs=$5
    ./bin/gen "out/$id.mov" "$kind" $genargs
    ./bin/measure "out/$id.mov" $line "$mode" "out/$id" > "out/$id.json"
    echo "$id|$kind|$mode|$genargs" >> out/manifest.txt
}

SLIDE="300 1299.5 300 100"
SCALE="300 400 300 900"
FADE="300 480 300 820"

clip 01 slide position "$SLIDE" "curve=spring response=0.50 damping=0.80"
clip 02 slide position "$SLIDE" "curve=spring response=0.35 damping=0.60"
clip 03 slide position "$SLIDE" "curve=spring response=0.55 damping=0.825"
clip 04 slide position "$SLIDE" "curve=spring response=0.30 damping=1.00"
clip 05 slide position "$SLIDE" "curve=spring response=0.60 damping=0.45"
clip 06 slide position "$SLIDE" "curve=bezier x1=0.25 y1=0.1 x2=0.25 y2=1.0 dur=0.35"
clip 07 slide position "$SLIDE" "curve=bezier x1=0.42 y1=0 x2=0.58 y2=1 dur=0.40"
clip 08 slide position "$SLIDE" "curve=linear dur=0.30"
clip 09 slide position "$SLIDE" "curve=spring response=0.50 damping=0.80 fps=120"
clip 10 slide position "$SLIDE" "curve=spring response=0.50 damping=0.80 fps=30"
clip 11 scale scale "$SCALE" "curve=spring response=0.40 damping=0.55"
clip 12 fade opacity "$FADE" "curve=bezier x1=0.42 y1=0 x2=0.58 y2=1 dur=0.30"
clip 13 slide position "$SLIDE" "curve=spring response=0.50 damping=0.80 start=0.5083"
clip 14 slide position "$SLIDE" "curve=spring response=0.50 damping=0.80 bitrate=400000"
clip 15 slide position "$SLIDE" "curve=spring response=0.35 damping=0.60 bitrate=400000"
clip 16 slide position "$SLIDE" "curve=bezier x1=0.42 y1=0 x2=0.58 y2=1 dur=0.40 bitrate=400000"
clip 17 slide position "520 1299.5 520 100" "curve=spring response=0.50 damping=0.80 probe=x520"
clip 18 slide position "$SLIDE" "curve=spring response=0.35 damping=0.60 scrim=0.5 bitrate=100000"
clip 19 slide position "$SLIDE" "curve=spring response=0.50 damping=0.80 drop=0.25"
clip 20 fade opacity "$FADE" "curve=spring response=0.35 damping=1.00"
clip 21 scale scale "$SCALE" "curve=spring response=0.40 damping=0.55 bitrate=400000"
clip 22 fade opacity "$FADE" "curve=spring response=0.35 damping=1.00 panel=light"

./bin/report out | tee out/table.md
