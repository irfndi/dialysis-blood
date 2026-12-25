# CI run fixtures

Captured from the GitHub API (`gh run view <id> --json ...` + `gh api .../actions/runs/<id>/jobs`)
for irfndi/dialysis-blood, shaping `{"run": {...}, "jobs": [...]}` as `scripts/classify-run.py` reads.

| Fixture | Run | Date (UTC) | What it shows |
| --- | --- | --- | --- |
| `capacity-cancel.json` | 51643633245 | 2026-12-25 | CI on `fix/packaging-opt-in-aliases`; `macos` job concluded `cancelled` with `steps: []`, labels `["macos-latest"]`, 12:12:50Z→12:27:50Z (900s wait); other jobs green. |
| `lock-pin-failure.json` | 51788789848 | 2026-12-25 | CI failure; `test`, `macos`, `windows-cross` failed at step `Fetch Blood dependencies` (stale `package.lock` ref pin). |
| `green.json` | 51796288335 | 2026-12-25 | CI push on `main`, all jobs succeeded (including `macos`). |
| `lock-pin.log` | 51788789848 | 2026-12-25 | The failing `package.lock` ref-pin lines from `gh run view 51788789848 --log-failed`. |
