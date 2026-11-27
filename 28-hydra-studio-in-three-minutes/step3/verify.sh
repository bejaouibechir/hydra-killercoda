#!/bin/bash
OUT=/root/lab/retail-revenue/jobs/job1/data/revenue-by-region.csv
[ -f "$OUT" ] || exit 1
# The header plus 12 region x category groups.
[ "$(wc -l < "$OUT")" -ge 13 ] || exit 1
curl -fsS http://127.0.0.1:5678/api/runs 2>/dev/null | grep -q '"status":"success"' || exit 1
exit 0
