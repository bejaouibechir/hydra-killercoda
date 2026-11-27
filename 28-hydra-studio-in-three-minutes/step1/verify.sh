#!/bin/bash
# The engine answers, however it got installed: the lab's venv, the PATH symlink,
# or the pip command the learner ran in this step.
for c in hdrctl /opt/hydra/bin/hdrctl /usr/local/bin/hdrctl; do
  "$c" --version 2>/dev/null | grep -qi "hydra" && exit 0
done
exit 1
