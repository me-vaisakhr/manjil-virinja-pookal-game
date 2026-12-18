#!/bin/bash
set -eu
cd "$(dirname "$0")"
export HOME="$PWD/home"
mkdir -p "$HOME"
ver=$1
shift
case "$ver" in *[!a-zA-Z0-9_]*|"") echo "Expected project version or label"; exit 1;; esac
godot --headless --quit-after 220 --path "${GAME:-../../Motion$ver}" --log-file "$PWD/exact$ver.log" --script "$PWD/exact.gd" -- "$PWD/exact$ver.bin" "$@" >exact_run$ver.log 2>&1 || { tail -20 exact_run$ver.log; exit 1; }
if grep -q "ERROR" "exact_run$ver.log" || ! grep -q "Motion audit export complete" "exact_run$ver.log"; then tail -20 "exact_run$ver.log"; exit 1; fi
if [ ! -f exact ] || [ exact.cpp -nt exact ] || [ nearest.cpp -nt exact ]; then clang++ -std=c++17 -O3 exact.cpp -o exact;fi
./exact "exact$ver.bin" >"exact$ver.csv"
python3 report.py "exact$ver.csv"
