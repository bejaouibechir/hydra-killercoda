#!/bin/bash
curl -fsS http://127.0.0.1:5678/api/health 2>/dev/null | grep -q '"status":"ok"' || exit 1
curl -fsS http://127.0.0.1:5678/api/projects 2>/dev/null | grep -q 'retail-revenue' || exit 1
exit 0
