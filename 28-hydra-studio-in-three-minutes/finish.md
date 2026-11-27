# Done

Three minutes, no install, and you ran a real pipeline in a visual editor whose source of truth is a folder of YAML files in a git repository.

What you can check next, if you are evaluating Hydra against another tool:

- **The same project from the command line** — `hdrctl run`, `--dry-run`, `hdrctl validate`, and the error messages the engine prints. Labs 1 to 7 of the main collection.
- **`hdrctl serve` as a REST API** — the API returns exactly what the CLI prints. Lab 4.
- **Orchestration** — projects, threads, stages, sub-projects, retries and fallbacks. Labs 19 to 27.

Tested with Hydra ETL 0.22.0.

- Documentation and tutorials: https://hydraetl.com
- Package: `pip install "hydra-etl[server]"`
