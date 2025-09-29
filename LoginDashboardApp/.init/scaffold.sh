#!/usr/bin/env bash
set -euo pipefail
WORKDIR="/home/kavia/workspace/code-generation/login-dashboard-4117-2608/LoginDashboardApp"
mkdir -p "$WORKDIR" && cd "$WORKDIR"
# Skip if project exists
if [ -f package.json ] || [ -f angular.json ]; then echo "scaffold-001: project files present, skipping"; exit 0; fi
# Ensure directory empty
shopt -s dotglob
if [ "$(ls -A "$WORKDIR" 2>/dev/null | wc -l)" -ne 0 ]; then echo "scaffold-001: workspace not empty and no project files; aborting" >&2; exit 5; fi
# Use global ng; force npm
if ! command -v ng >/dev/null 2>&1; then echo "scaffold-001: ng not available" >&2; exit 6; fi
# Try in-place scaffold; if fails due to CLI restrictions, scaffold in temp and copy
set +e
ng new . --defaults --skip-git --routing=false --style=css --packageManager=npm --skip-install >/tmp/ng_new_out 2>&1
NG_EXIT=$?
set -e
if [ $NG_EXIT -ne 0 ] || [ ! -f package.json ] || [ ! -f angular.json ]; then
  # fallback: create temp dir project then copy
  TMPDIR=$(mktemp -d)
  ng new "$TMPDIR/tempproj" --defaults --skip-git --routing=false --style=css --packageManager=npm --skip-install >/tmp/ng_new_out 2>&1 || { echo "scaffold-001: ng new fallback failed; see /tmp/ng_new_out" >&2; exit 7; }
  cp -a "$TMPDIR/tempproj/." "$WORKDIR/"
  rm -rf "$TMPDIR"
fi
# Validate created files
if [ ! -f package.json ] || [ ! -f angular.json ]; then echo "scaffold-001: expected project files missing after scaffold" >&2; exit 8; fi
# Insert Google Fonts Poppins link if index.html exists
if [ -f src/index.html ]; then
  grep -q "fonts.googleapis.com.*Poppins" src/index.html >/dev/null 2>&1 || sed -i '1i<link href="https://fonts.googleapis.com/css2?family=Poppins:wght@300;400;700&display=swap" rel="stylesheet">' src/index.html
fi
