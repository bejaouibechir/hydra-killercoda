# Open Studio

Studio is already serving on port 5678 of this environment.

**[Open Hydra Studio]({{TRAFFIC_HOST1_5678}})**

If the tab above does not open, use the **Hydra Studio** tab at the top of this window.

On the home page you will see one project card, **retail-revenue**. Open it, then open the workflow **workflow1** and its job **job1**.

What you are looking at was not drawn in Studio. It was scaffolded on disk by `hdrctl init` and written as YAML; Studio read those files and laid out the graph:

- one source — `orders_csv`, 480 rows of retail orders
- five transformations — Cast, Filter, Derive, Aggregate, Sort
- one destination — `revenue_csv`

Click **Check** once Studio is open.
