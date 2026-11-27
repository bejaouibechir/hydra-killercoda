#!/bin/bash
T=/root/lab/retail-revenue/jobs/job1/transformations.yaml
[ -f "$T" ] || exit 1
grep -q "calculate:" "$T" || exit 1
grep -q "aggregate:" "$T" || exit 1
exit 0
