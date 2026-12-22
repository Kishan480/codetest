#!/usr/bin/env bash
# CodeGuard scanner: runs whatever analyzers are installed, auto-detects languages,
# uploads SARIF to the server, and exits non-zero if the quality gate fails.
#
# Required env: CG_URL (e.g. http://10.0.1.50:8080), CG_API_TOKEN, CG_PROJECT
# Optional env: CG_BRANCH, CG_COMMIT (default: from git)
set -uo pipefail

: "${CG_URL:?set CG_URL}" "${CG_API_TOKEN:?set CG_API_TOKEN}" "${CG_PROJECT:?set CG_PROJECT}"
BRANCH="${CG_BRANCH:-$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo main)}"
COMMIT="${CG_COMMIT:-$(git rev-parse HEAD 2>/dev/null || echo "")}"
OUT="${CG_OUT:-.codeguard}"
mkdir -p "$OUT"; rm -f "$OUT"/*.sarif
have() { command -v "$1" >/dev/null 2>&1; }
has_files() { find . -path ./node_modules -prune -o -path ./.git -prune -o -name "$1" -print -quit 2>/dev/null | grep -q .; }
log() { echo "[codeguard] $*"; }

# 1. Multi-language SAST (Python, Java, C#, JS/TS, React ...)
if have semgrep; then
  log "semgrep"; semgrep scan --config p/default --sarif --output "$OUT/semgrep.sarif" --quiet --exclude node_modules || true
fi

# 2. Dependencies / IaC / Docker (npm, pip, NuGet, Maven, Gradle lockfiles)
if have trivy; then
  log "trivy"; trivy fs --scanners vuln,misconfig --severity MEDIUM,HIGH,CRITICAL --format sarif --output "$OUT/trivy.sarif" --quiet . || true
fi

# 3. Secrets
if have gitleaks; then
  log "gitleaks"; gitleaks detect --source . --report-format sarif --report-path "$OUT/gitleaks.sarif" --redact --exit-code 0 --no-banner || true
fi

# 4. Python
if have ruff && has_files '*.py'; then
  log "ruff"; ruff check . --select E,F,B,S,C90 --output-format sarif --output-file "$OUT/ruff.sarif" || true
fi

# 5. JS / TS / React: every folder with package.json + an eslint config
#    (run `npm install` first; needs @microsoft/eslint-formatter-sarif as a devDependency)
if have npx; then
  while IFS= read -r pj; do
    d=$(dirname "$pj")
    if { compgen -G "$d/eslint.config.*" || compgen -G "$d/.eslintrc*"; } >/dev/null && [ -d "$d/node_modules" ]; then
      log "eslint in $d"
      (cd "$d" && npx --no-install eslint . -f @microsoft/eslint-formatter-sarif -o "$OLDPWD/$OUT/eslint-$(basename "$(pwd)").sarif") || true
    fi
  done < <(find . -name node_modules -prune -o -name package.json -print)
fi

# 6. .NET: Roslyn compiler + analyzers emit SARIF natively (solution if present, else projects)
if have dotnet; then
  TARGETS=$(find . -maxdepth 3 \( -name '*.sln' -o -name '*.slnx' \) | head -3)
  [ -z "$TARGETS" ] && TARGETS=$(find . -maxdepth 3 -name '*.csproj' | head -5)
  for t in $TARGETS; do
    log "dotnet build $t"
    dotnet build "$t" -p:ErrorLog="$PWD/$OUT/dotnet-$(basename "$t").sarif%2Cversion=2.1" \
      -p:EnableNETAnalyzers=true -p:AnalysisLevel=latest-recommended -v q || true
  done
fi

# 7. Java: PMD (SARIF output)
if have pmd && has_files '*.java'; then
  log "pmd"; pmd check -d . -R rulesets/java/quickstart.xml -f sarif -r "$OUT/pmd.sarif" || true
fi

# 8. Optional: CNES report from a SonarQube server (needs SONAR_URL, SONAR_TOKEN, SONAR_PROJECT, CNES_JAR)
EXTRA=()
if [ -n "${CNES_JAR:-}" ] && [ -n "${SONAR_URL:-}" ] && [ -f "$CNES_JAR" ] && have java; then
  log "cnes report"
  mkdir -p "$OUT/cnes"
  java -jar "$CNES_JAR" -s "$SONAR_URL" -t "${SONAR_TOKEN:-}" -p "${SONAR_PROJECT:-$CG_PROJECT}" -o "$OUT/cnes" || true
  for f in "$OUT"/cnes/*; do [ -f "$f" ] && EXTRA+=(-F "artifact=@$f"); done
fi

shopt -s nullglob
FILES=("$OUT"/*.sarif)
[ ${#FILES[@]} -eq 0 ] && { log "no SARIF produced; install at least one scanner"; exit 2; }
ARGS=("${EXTRA[@]}"); for f in "${FILES[@]}"; do ARGS+=(-F "sarif=@$f"); done

log "uploading ${#FILES[@]} report(s) as $CG_PROJECT @ $BRANCH"
RESP=$(curl -sS --fail-with-body -X POST "$CG_URL/api/ingest" \
  -H "Authorization: Bearer $CG_API_TOKEN" \
  --form-string "project=$CG_PROJECT" --form-string "branch=$BRANCH" --form-string "commit=$COMMIT" --form-string "root=$PWD" \
  "${ARGS[@]}") || { log "upload failed: $RESP"; exit 3; }
echo "$RESP"
python3 - "$RESP" <<'PY'
import json,sys
r=json.loads(sys.argv[1]); print(f"\n[codeguard] {r['issues']} issues, {r['new_issues']} new")
for g in r["gate"]: print(f"  {'OK  ' if g['ok'] else 'FAIL'} {g['metric']}: {g['value']} (limit {g['limit']})")
sys.exit(0 if r["gate_passed"] else 1)
PY
