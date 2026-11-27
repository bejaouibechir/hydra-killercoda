#!/bin/bash
# No `set -e`. A failed step in this lab must degrade into a readable page,
# never into a dead port and the proxy's error page.
set +e

PORT=5678
LAB=/root/lab
PROJ=$LAB/retail-revenue
VENV=/opt/hydra
PY=$VENV/bin/python
PIP="$VENV/bin/pip"
HDR=$VENV/bin/hdrctl
STATE=/tmp/hydra-state
LOG=/tmp/hydra-setup.log
HOLDING=/root/.hydra-holding.py

mkdir -p "$LAB"
: > "$LOG"
echo installing > "$STATE"

say() { echo "[$(date -u +%H:%M:%S)] $*" >> "$LOG"; }

# ---------------------------------------------------------------- holding page
# Killercoda's port proxy serves its own error page when nothing listens on the
# port. A visitor clicking the step 1 link during the install, or after a failed
# one, would read that as a broken product. So something answers on this port
# from the first second: it reports the real state and refreshes itself until
# Studio takes over. Written inline on purpose — no asset to be delivered late,
# nothing to fetch.
cat > "$HOLDING" <<'HOLDPY'
import http.server, pathlib, socketserver

PORT = 5678
STATE_FILE = pathlib.Path("/tmp/hydra-state")
LOG_FILE = pathlib.Path("/tmp/hydra-setup.log")

MESSAGES = {
    "installing": (
        "Setting up Hydra ETL", "#3ba3f0",
        "Downloading and installing the engine and Hydra Studio. This usually "
        "takes about 40 seconds on a cold container.",
        "This page refreshes on its own. Nothing to do.",
    ),
    "starting": (
        "Starting Hydra Studio", "#3ba3f0",
        "The engine is installed and the project is built. Studio is binding to "
        "its port.",
        "This page refreshes on its own. A few seconds.",
    ),
    "retrying": (
        "Retrying the install", "#f0a23c",
        "The package index did not answer on the first attempt, which happens on "
        "a fresh container with a cold network. The lab is trying again by itself.",
        "This page refreshes on its own. No action needed from you.",
    ),
    "failed": (
        "This sandbox cannot reach the package index", "#f0a23c",
        "Hydra ETL installs from PyPI, and this container is not reaching it right "
        "now. That is a property of the sandbox, not of the product: the same "
        "command, pip install \"hydra-etl[server]\", takes under a minute on an "
        "ordinary machine.",
        "The lab keeps retrying in the background, so leaving this tab open is "
        "often enough. Otherwise restart the scenario, or install it locally — "
        "hydraetl.com.",
    ),
}

PAGE = """<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<title>{title} — Hydra ETL</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="refresh" content="{refresh}">
<style>
 :root {{ color-scheme: dark; }}
 body {{ margin:0; min-height:100vh; display:flex; align-items:center;
   justify-content:center; background:#0b1220; color:#e8edf7;
   font:16px/1.6 ui-sans-serif,system-ui,-apple-system,"Segoe UI",sans-serif; }}
 main {{ max-width:40rem; padding:2.5rem; }}
 h1 {{ font-size:1.45rem; margin:0 0 1rem; font-weight:650; letter-spacing:-.01em; }}
 p {{ margin:0 0 1rem; color:#b9c4d8; }}
 .dot {{ display:inline-block; width:.55rem; height:.55rem; border-radius:50%;
   background:{dot}; margin-right:.6rem; vertical-align:.08rem;
   animation:pulse 1.4s ease-in-out infinite; }}
 @keyframes pulse {{ 0%,100% {{ opacity:1 }} 50% {{ opacity:.25 }} }}
 .hint {{ font-size:.92rem; color:#8794ab; border-top:1px solid #1d2840;
   padding-top:1rem; margin-top:1.5rem; }}
 code {{ color:#cdd8ec; }}
 pre {{ background:#070d18; border:1px solid #1d2840; border-radius:.5rem;
   padding:.9rem; overflow:auto; font-size:.78rem; color:#7f8ca3; margin-top:1rem; }}
</style></head>
<body><main>
<h1><span class="dot"></span>{title}</h1>
<p>{body}</p>
<p class="hint">{hint}</p>
{log}
</main></body></html>
"""


def state():
    try:
        s = STATE_FILE.read_text().strip()
    except OSError:
        s = "installing"
    return s if s in MESSAGES else "installing"


def tail_log(lines=12):
    try:
        return "".join(LOG_FILE.read_text(errors="replace").splitlines(True)[-lines:])
    except OSError:
        return ""


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def _respond(self, body=b"", ctype="text/html; charset=utf-8"):
        self.send_response(200)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        if body:
            self.wfile.write(body)

    def do_GET(self):
        s = state()
        # Lets the step verifications tell this page apart from a live Studio.
        if self.path.startswith("/api/"):
            self._respond(b'{"status":"starting","holding":true}', "application/json")
            return
        title, dot, body, hint = MESSAGES[s]
        log = ""
        if s == "failed":
            t = tail_log()
            if t:
                log = "<pre>" + t.replace("&", "&amp;").replace("<", "&lt;") + "</pre>"
        self._respond(PAGE.format(
            title=title, body=body, hint=hint, dot=dot,
            refresh="10" if s == "failed" else "5", log=log,
        ).encode())

    def do_HEAD(self):
        self._respond()

    def log_message(self, *a):
        pass


class Server(socketserver.ThreadingTCPServer):
    allow_reuse_address = True
    daemon_threads = True


Server(("0.0.0.0", PORT), Handler).serve_forever()
HOLDPY

start_holding() {
  pgrep -f "$HOLDING" >/dev/null && return 0
  nohup setsid python3 "$HOLDING" >/dev/null 2>&1 &
  sleep 1
}
stop_holding() {
  pkill -f "$HOLDING" 2>/dev/null
  for _ in $(seq 1 10); do
    pgrep -f "$HOLDING" >/dev/null || break
    sleep 0.5
  done
}
start_holding
say "holding page answering on :$PORT"

studio_up() {
  curl -fsS --max-time 4 "http://127.0.0.1:$PORT/api/health" 2>/dev/null \
    | grep -q '"version"'
}

# --------------------------------------------------------------------- install
make_venv() {
  [ -x "$PY" ] && return 0
  apt-get install -y -qq python3-venv >/dev/null 2>&1
  python3 -m venv "$VENV" >>"$LOG" 2>&1 && return 0
  say "venv module unavailable, trying virtualenv"
  python3 -m pip install --quiet --break-system-packages virtualenv >>"$LOG" 2>&1
  python3 -m virtualenv "$VENV" >>"$LOG" 2>&1 && return 0
  say "no isolated environment possible, using the system interpreter"
  PY=$(command -v python3)
  PIP="python3 -m pip --break-system-packages"
  HDR=$(command -v hdrctl || echo /usr/local/bin/hdrctl)
  return 0
}

hydra_ok() {
  [ -x "$HDR" ] && "$HDR" --version >/dev/null 2>&1 || return 1
  # So the learner's own `hdrctl --version` in the terminal answers too.
  [ "$HDR" = /usr/local/bin/hdrctl ] || ln -sf "$HDR" /usr/local/bin/hdrctl 2>/dev/null
  return 0
}

install_hydra() {
  make_venv
  hydra_ok && return 0

  # Attempt 1: the normal path.
  # shellcheck disable=SC2086
  $PIP install --no-input --disable-pip-version-check --retries 5 --timeout 40 \
      "hydra-etl[server]>=0.22,<0.23" >>"$LOG" 2>&1
  hydra_ok && return 0
  say "attempt 1 failed"
  echo retrying > "$STATE"

  # Attempt 2: no cache, index named explicitly. Survives a half-written cache
  # entry and an index resolved through a stale mirror.
  # shellcheck disable=SC2086
  $PIP install --no-input --no-cache-dir --retries 5 --timeout 60 \
      --index-url https://pypi.org/simple \
      "hydra-etl[server]>=0.22,<0.23" >>"$LOG" 2>&1
  hydra_ok && return 0
  say "attempt 2 failed"

  # Attempt 3: engine first, server extras separately, so one unavailable wheel
  # in the extras cannot block the whole install.
  # shellcheck disable=SC2086
  $PIP install --no-input --no-cache-dir --retries 5 --timeout 60 \
      "hydra-etl>=0.22,<0.23" >>"$LOG" 2>&1
  # shellcheck disable=SC2086
  $PIP install --no-input --no-cache-dir --retries 5 --timeout 60 \
      uvicorn fastapi >>"$LOG" 2>&1
  hydra_ok && return 0
  say "attempt 3 failed"
  return 1
}

# --------------------------------------------------------------------- project
build_project() {
  [ -f "$PROJ/jobs/job1/transformations.yaml" ] && return 0
  cd "$LAB" || return 1
  "$HDR" init retail-revenue --template csv >>"$LOG" 2>&1 || return 1
  rm -f "$PROJ/jobs/job1/data/input.csv"

  "$PY" - "$PROJ/jobs/job1/data/orders.csv" <<'PY' >>"$LOG" 2>&1
import csv, random, sys
random.seed(7)
regions = ["North", "South", "East", "West"]
cats = ["Hardware", "Software", "Services"]
rows = []
for i in range(1, 481):
    rows.append({
        "order_id": f"ORD-{i:04d}",
        "region": random.choice(regions),
        "category": random.choice(cats),
        "quantity": random.randint(1, 12),
        "unit_price": round(random.uniform(9.5, 899.0), 2),
        "discount_pct": random.choice([0, 0, 0, 5, 10, 15, 20]),
        "status": random.choice(["paid", "paid", "paid", "paid", "refunded", "pending"]),
    })
with open(sys.argv[1], "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0]))
    w.writeheader()
    w.writerows(rows)
PY
  [ -s "$PROJ/jobs/job1/data/orders.csv" ] || return 1

  cat > "$PROJ/jobs/job1/sources.yaml" <<'Y'
sources:
  orders_csv:
    type: csv
    extract:
      table: data/orders.csv
      batch_size: 50000
Y

  cat > "$PROJ/jobs/job1/transformations.yaml" <<'Y'
steps:
  - cast:
      mapping:
        quantity: int
        unit_price: float
        discount_pct: float
  - filter:
      expr: "status == 'paid'"
  - calculate:
      column: net_revenue
      expr: "quantity * unit_price * (1 - discount_pct / 100)"
  - aggregate:
      by: [region, category]
      agg:
        net_revenue: {func: sum, col: net_revenue}
        orders: {func: count, col: order_id}
        avg_unit_price: {func: mean, col: unit_price}
  - sort:
      by: [net_revenue]
      ascending: false
Y

  cat > "$PROJ/jobs/job1/destinations.yaml" <<'Y'
destinations:
  revenue_csv:
    type: csv
    load:
      table: data/revenue-by-region.csv
      mode: replace
Y

  cat > "$PROJ/jobs/job1/pipeline.yaml" <<'Y'
pipeline:
  from: orders_csv
  to: revenue_csv
Y

  # No output at setup time: no Check can pass on pre-computed data.
  rm -f "$PROJ/jobs/job1/data/revenue-by-region.csv"
  return 0
}

# ---------------------------------------------------------------------- studio
start_studio() {
  echo starting > "$STATE"
  stop_holding
  cd "$LAB" || return 1
  nohup setsid "$HDR" serve --host 0.0.0.0 --port "$PORT" --workspace "$LAB" \
    >/tmp/studio.log 2>&1 &
  for _ in $(seq 1 45); do
    studio_up && break
    sleep 1
  done
  studio_up || { say "serve did not answer; see /tmp/studio.log"; return 1; }
  ensure_project_open
  echo ready > "$STATE"
  say "studio ready"
  return 0
}

# The project card is already on the Studio home page when the learner lands.
# Idempotent, so the watchdog can call it on a Studio the learner started.
ensure_project_open() {
  [ -f "$PROJ/jobs/job1/transformations.yaml" ] || return 1
  curl -fsS --max-time 6 "http://127.0.0.1:$PORT/api/projects" 2>/dev/null \
    | grep -q 'retail-revenue' && return 0
  curl -fsS --max-time 10 -X POST "http://127.0.0.1:$PORT/api/projects/open" \
    -H 'Content-Type: application/json' \
    -d "{\"path\": \"$PROJ\"}" >/tmp/open.log 2>&1
}

# ------------------------------------------------------------------ first pass
if install_hydra && build_project && start_studio; then
  :
else
  say "first pass incomplete"
  echo failed > "$STATE"
  start_holding
fi
touch /tmp/setup-done

# -------------------------------------------------------------------- watchdog
# Lives as long as the container. Three jobs: keep retrying whatever failed, put
# Studio back if it dies, and finish the setup around a learner who installed
# the engine by hand in step 1. Either way the port keeps answering, so a visitor
# arriving at any moment gets a page that says what is happening.
(
  while true; do
    sleep 10

    if hydra_ok; then
      build_project          # idempotent; returns at once once it exists
      if studio_up; then
        ensure_project_open  # also covers a Studio the learner started
        echo ready > "$STATE"
        continue
      fi
      pgrep -f "hdrctl serve" >/dev/null && continue   # bound, not answering yet
      start_holding
      say "studio not answering, restarting it"
      start_studio && continue
      echo failed > "$STATE"
      start_holding
      sleep 20
      continue
    fi

    start_holding
    echo retrying > "$STATE"
    say "engine still missing, retrying the install"
    install_hydra && build_project && start_studio && continue
    echo failed > "$STATE"
    start_holding
    sleep 50
  done
) >/dev/null 2>&1 &
