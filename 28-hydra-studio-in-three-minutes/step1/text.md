# Check the engine answers

Thirty seconds of insurance before anything else. This sandbox installs Hydra ETL from PyPI when the container starts, and a container with a cold network sometimes misses that download.

Ask the engine its version:

`hdrctl --version`{{exec}}

**If you see a version line** — `hydra 0.22.0 | Hydra ETL Framework | ...` — the install is good. Go to step 2.

**If you see `command not found`**, install it yourself. One command, no configuration:

`python3 -m pip install --break-system-packages "hydra-etl[server]" || python3 -m pip install "hydra-etl[server]"`{{exec}}

`hdrctl --version`{{exec}}

Once that prints a version, wait about fifteen seconds and go to step 2: the lab's watchdog notices the engine, builds the demo project and starts Studio by itself. If you would rather not wait, do it in one command:

`cd /root/lab && nohup hdrctl serve --host 0.0.0.0 --port 5678 --workspace /root/lab > /tmp/studio.log 2>&1 &`{{exec}}

Two things worth knowing, since they are the honest version of what this lab does rather than a promise: the setup retries the install on its own, up to three different ways, and the port always answers — while the engine is installing you get a status page, not a proxy error.

Click **Check** once `hdrctl --version` prints a version.
