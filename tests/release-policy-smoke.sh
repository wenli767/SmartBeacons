#!/usr/bin/env bash
# Exercise the release job's actual inline shell against a fake gh. No network or releases modified.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

awk '
  /^        run: \|$/ { run=1; next }
  run && /^          / { sub(/^          /, ""); print; next }
  run { exit }
' "$ROOT/.github/workflows/release.yml" > "$WORK/workflow.sh"
test -s "$WORK/workflow.sh"
bash -n "$WORK/workflow.sh"

mkdir -p "$WORK/bin" "$WORK/run"
cat > "$WORK/bin/gh" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
case "$1 $2" in
  'release view')
    if [[ "$*" == *'isDraft'* ]]; then
      if [[ "$MOCK_DRAFT" == missing ]]; then exit 1; fi
      printf '%s\n' "$MOCK_DRAFT"
    else
      printf '%s\n' "$MOCK_ASSETS"
    fi
    ;;
  'release download')
    echo download >> "$MOCK_LOG"
    if [[ "$MOCK_DOWNLOAD_FAIL" == 1 ]]; then exit 1; fi
    while (($#)); do
      if [[ "$1" == --dir ]]; then shift; dest="$1"; break; fi
      shift
    done
    cp "$MOCK_REMOTE" "$dest/$MOCK_PACKAGE"
    ;;
  'release upload') echo upload >> "$MOCK_LOG" ;;
  'release create') echo create >> "$MOCK_LOG" ;;
  *) echo "unexpected gh action: $*" >&2; exit 2 ;;
esac
MOCK
chmod +x "$WORK/bin/gh"

PACKAGE='SmartBeacons-v0.5.0-alpha.5.zip'
printf 'expected archive' > "$WORK/run/$PACKAGE"
printf 'expected archive' > "$WORK/remote-same"
printf 'different archive' > "$WORK/remote-different"

run_case() {
  local name="$1" draft="$2" assets="$3" remote="$4" download_fail="$5" expected_status="$6" expected_actions="$7"
  : > "$WORK/actions"
  local actual_status=0
  (cd "$WORK/run" && \
    env PATH="$WORK/bin:$PATH" GH_TOKEN=mock GH_REPO=mock/repo RELEASE_TAG=v0.5.0-alpha.5 \
      MOCK_DRAFT="$draft" MOCK_ASSETS="$assets" MOCK_REMOTE="$remote" \
      MOCK_DOWNLOAD_FAIL="$download_fail" MOCK_LOG="$WORK/actions" MOCK_PACKAGE="$PACKAGE" \
      bash "$WORK/workflow.sh") > "$WORK/out" 2>&1 || actual_status=$?
  if [[ "$expected_status" == success && "$actual_status" -ne 0 ]] ||
     [[ "$expected_status" == failure && "$actual_status" -eq 0 ]] ||
     [[ "$(cat "$WORK/actions")" != "$expected_actions" ]]; then
    echo "FAIL: $name (exit=$actual_status, actions=$(cat "$WORK/actions"))" >&2
    cat "$WORK/out" >&2
    exit 1
  fi
  echo "PASS: $name"
}

run_case 'new draft release' missing '' "$WORK/remote-same" 0 success create
run_case 'existing draft without archive' true '' "$WORK/remote-same" 0 success upload
run_case 'existing identical archive' true "$PACKAGE" "$WORK/remote-same" 0 success download
run_case 'existing different archive is preserved' true "$PACKAGE" "$WORK/remote-different" 0 failure download
run_case 'download failure stops safely' true "$PACKAGE" "$WORK/remote-same" 1 failure download
run_case 'published release is not changed' false "$PACKAGE" "$WORK/remote-same" 0 failure ''
