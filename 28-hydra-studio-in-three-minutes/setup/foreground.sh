#!/bin/bash
echo "Starting Hydra Studio (about 40 seconds)..."
while [ ! -f /tmp/setup-done ]; do sleep 1; done
cd /root/lab
clear
echo "Hydra Studio is running. Follow step 1 — you will not need this terminal."
