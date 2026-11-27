#!/bin/bash
set -e

LAB=/root/lab
PROJ=$LAB/retail-revenue

mkdir -p "$LAB"
apt-get install -y -qq python3-venv >/dev/null 2>&1 || true
python3 -m venv /opt/hydra
/opt/hydra/bin/pip install --quiet "hydra-etl[server]>=0.22,<0.23"
ln -sf /opt/hydra/bin/hdrctl /usr/local/bin/hdrctl

# --- A project with a workflow already drawn and real data to run it on.
cd "$LAB"
hdrctl init retail-revenue --template csv >/dev/null 2>&1
rm -f "$PROJ/jobs/job1/data/input.csv"

/opt/hydra/bin/python - "$PROJ/jobs/job1/data/orders.csv" <<'PY'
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

# No output file at setup time: nothing can pass a Check on pre-computed data.
rm -f "$PROJ/jobs/job1/data/revenue-by-region.csv"

# --- Studio, reachable from outside the container.
cd "$LAB"
nohup hdrctl serve --host 0.0.0.0 --port 5678 --workspace "$LAB" \
  > /tmp/studio.log 2>&1 &

for _ in $(seq 1 60); do
  curl -fsS -o /dev/null http://127.0.0.1:5678/api/health 2>/dev/null && break
  sleep 1
done

# The project is already on the Studio home page when the learner arrives.
curl -fsS -X POST http://127.0.0.1:5678/api/projects/open \
  -H 'Content-Type: application/json' \
  -d "{\"path\": \"$PROJ\"}" > /tmp/open.log 2>&1 || true

touch /tmp/setup-done
