#!/bin/bash
echo "Setting up Hydra Studio (about 40 seconds on a cold container)..."
while [ ! -f /tmp/setup-done ]; do sleep 1; done
cd /root/lab
clear
case "$(cat /tmp/hydra-state 2>/dev/null)" in
  ready)
    echo "Hydra Studio is running. Follow step 1 — you will not need this terminal."
    ;;
  *)
    echo "The install did not finish on the first attempt and the lab is retrying"
    echo "in the background. The step 1 link already works: it shows the current"
    echo "state and refreshes itself until Studio answers."
    echo
    echo "To watch it:  tail -f /tmp/hydra-setup.log"
    ;;
esac
