# The canvas was a view of your repository

This is the only step with a terminal. Two commands.

The pipeline you just ran, as it sits on disk:

`cat /root/lab/retail-revenue/jobs/job1/transformations.yaml`{{exec}}

Five keys — `cast`, `filter`, `calculate`, `aggregate`, `sort` — in the order of the five boxes on the canvas. Note that the box Studio labels **Derive** writes `calculate` in the YAML; the palette label and the DSL operation are not always the same word.

And the result of the run:

`cat /root/lab/retail-revenue/jobs/job1/data/revenue-by-region.csv`{{exec}}

That is the whole claim of this lab. There is no Studio format, no export step, no database holding a second copy of the graph. Edit the YAML in your editor and Studio redraws it; move a box in Studio and the YAML changes. `git diff` works on both.

For the same project driven entirely from the command line, including `hdrctl serve` as a REST API, see the other labs in this collection.

Click **Check** to finish.
