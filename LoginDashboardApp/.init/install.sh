#!/usr/bin/env bash
set -euo pipefail
WORKDIR="/home/kavia/workspace/code-generation/login-dashboard-4117-2608/LoginDashboardApp"
PACKAGE_MANAGER="npm"
cd "$WORKDIR"
if [ ! -f package.json ]; then echo "install-001: package.json missing; run scaffold" >&2; exit 4; fi
# Deterministic install
if [ -f package-lock.json ]; then npm ci --no-audit --no-fund --silent; else npm i --no-audit --no-fund --silent; fi
# Determine system chrome path
SYSTEM_CHROME=""
for p in /usr/bin/chromium-browser /usr/bin/chromium /usr/bin/google-chrome-stable /usr/bin/google-chrome; do
  [ -x "$p" ] && { SYSTEM_CHROME="$p"; break; }
done
# Required testing packages
REQUIRED=("@angular-devkit/build-angular" "karma" "jasmine-core" "karma-jasmine" "karma-chrome-launcher")
# Determine which required are missing from package.json (dependencies or devDependencies)
MISSING=()
while read -r dep; do
  [ -n "$dep" ] && MISSING+=("$dep")
done < <(node -e "const fs=require('fs'); try{const p=JSON.parse(fs.readFileSync('package.json','utf8')); const deps=Object.assign({}, p.dependencies||{}, p.devDependencies||{}); const req=[\"@angular-devkit/build-angular\",\"karma\",\"jasmine-core\",\"karma-jasmine\",\"karma-chrome-launcher\"]; req.forEach(r=>{ if(!deps[r]) console.log(r); }); }catch(e){ console.error('install-001: invalid package.json'); process.exit(2); }")
# If system chrome absent, ensure puppeteer present or scheduled to be installed
if [ -z "$SYSTEM_CHROME" ]; then
  if ! node -e "const p=JSON.parse(require('fs').readFileSync('package.json','utf8')); const deps=Object.assign({}, p.dependencies||{}, p.devDependencies||{}); process.exit(deps['puppeteer']?0:1)" 2>/dev/null; then
    MISSING+=("puppeteer")
  fi
fi
# Install missing dev deps if any (idempotent - npm will skip existing)
if [ ${#MISSING[@]} -gt 0 ]; then
  npm i --save-dev --no-audit --no-fund "${MISSING[@]}" --silent
fi
# If system chrome present AND puppeteer is present (installed or in package.json), export PUPPETEER_SKIP_CHROMIUM_DOWNLOAD
if [ -n "$SYSTEM_CHROME" ]; then
  if node -e "const fs=require('fs'); try{const p=JSON.parse(fs.readFileSync('package.json','utf8')); const deps=Object.assign({}, p.dependencies||{}, p.devDependencies||{}); process.exit(deps['puppeteer']?0:1);}catch(e){process.exit(1);}" >/dev/null 2>&1; then
    TMP=/tmp/login_dashboard_chrome.sh.$$ 
    printf '%s\n' "# Chrome env for LoginDashboardApp" "export CHROME_BIN=$SYSTEM_CHROME" "export PUPPETEER_SKIP_CHROMIUM_DOWNLOAD=1" >"$TMP"
    # Atomically move into /etc/profile.d if different or absent
    if ! sudo test -f /etc/profile.d/login_dashboard_chrome.sh || ! sudo cmp -s "$TMP" /etc/profile.d/login_dashboard_chrome.sh; then
      sudo mv "$TMP" /etc/profile.d/login_dashboard_chrome.sh && sudo chmod 644 /etc/profile.d/login_dashboard_chrome.sh
    else
      rm -f "$TMP"
    fi
  fi
fi
# Validate required node modules exist in node_modules (check a subset to confirm install)
for m in "@angular-devkit/build-angular" "karma"; do
  if [ ! -d "node_modules/$m" ]; then echo "install-001: $m missing in node_modules after install" >&2; exit 6; fi
done
