---
"dialysis": patch
---

Give `analyze` a bounded parallel breadth-first walk (`--threads N`, 0 = auto pool, 1 = serial) with deterministic ordering and identical JSON to the serial walk, a real top-N `--largest` list (bytes desc, path asc tie-break, text and JSON), and dust-style output with binary size units (B/KiB/MiB/GiB) and proportional bar charts. Adds `scripts/bench-analyze.sh` and serial/parallel equality e2e checks; includes the logic for the status model in `analyze` only.
