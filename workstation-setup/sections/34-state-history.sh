# shellcheck shell=bash
# ============================================================================
# sections/34-state-history.sh - Section 34 - State Tracking / Install History
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 35   (legacy section ID 34)
# Entry point   : section_34_state_tracking_install_history()   registered in SECTION_FUNCS[34]
# Pre-change backup prompt : no
# In build profiles       : basic, power, devops, network, media, privacy, full
#
# WHAT IT DOES
#
# Read-only viewer for state tracking: shows where state.json/history.jsonl
# live, a summary of section results, and the most recent history events.
# Can export the state bundle (lib/30).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Section 34 ----------
section_34_state_tracking_install_history() {
  show_section_header "Section 34 - State Tracking / Install History"

  state_write_snapshot

  info "State tracking files:"
  echo "  State snapshot : $STATE_FILE"
  echo "  Event history  : $HISTORY_FILE"
  echo "  Export folder  : $STATE_EXPORT_DIR"
  echo

  if [[ -f "$STATE_FILE" ]]; then
    info "Current state summary:"
    if command -v python3 >/dev/null 2>&1; then
      python3 - "$STATE_FILE" <<'PY_STATE_SUMMARY' || true
import json, sys
with open(sys.argv[1], 'r', encoding='utf-8') as f:
    data=json.load(f)
summary=data.get('summary', {})
print(f"  Complete : {summary.get('complete', 0)}")
print(f"  Failed   : {summary.get('failed', 0)}")
print(f"  Running  : {summary.get('running', 0)}")
print(f"  Pending  : {summary.get('pending', 0)}")
print(f"  Run ID   : {data.get('run_id', '')}")
PY_STATE_SUMMARY
    else
      sed -n '1,40p' "$STATE_FILE"
    fi
  else
    warn "State snapshot does not exist yet."
  fi

  echo
  info "Most recent install-history events:"
  if [[ -s "$HISTORY_FILE" ]]; then
    if command -v python3 >/dev/null 2>&1; then
      python3 - "$HISTORY_FILE" <<'PY_STATE_HISTORY' || true
import json, sys
from collections import deque
rows=deque(maxlen=20)
with open(sys.argv[1], 'r', encoding='utf-8') as f:
    for line in f:
        line=line.strip()
        if not line:
            continue
        try:
            rows.append(json.loads(line))
        except Exception:
            continue
for row in rows:
    sid=row.get('section_id') or '-'
    label=row.get('label') or row.get('event') or '-'
    result=row.get('result') or '-'
    dur=row.get('duration_seconds', 0)
    ts=row.get('timestamp', '')
    event=row.get('event', '')
    print(f"  {ts} | {event:13} | {sid:>2} | {result:8} | {dur}s | {label}")
PY_STATE_HISTORY
    else
      tail -20 "$HISTORY_FILE"
    fi
  else
    warn "No history events recorded yet."
  fi

  echo
  if confirm "Export state/history bundle now?" "N"; then
    state_export_bundle
  fi

  success "State tracking / install history section completed."
}
