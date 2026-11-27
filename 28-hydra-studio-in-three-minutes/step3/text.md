# Run it

In Studio, with `workflow1` open, press **Run**.

The run takes well under a second. The run page shows the step `job1` succeeding, with its duration and its log lines.

What just happened: 480 orders were read, the `refunded` and `pending` ones dropped, a `net_revenue` column computed from quantity, unit price and discount, then the rows grouped into 12 region × category totals and sorted by revenue.

The result was written to `jobs/job1/data/revenue-by-region.csv`. You can open it from the Studio file browser, or wait for step 3.

One detail worth knowing before you compare Hydra to anything else: this run was not an in-browser preview. Studio asked the same engine that `hdrctl run` calls, in the same process that serves this page.

Click **Check** once the run shows as successful.
