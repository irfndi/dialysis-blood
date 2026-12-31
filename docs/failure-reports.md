# Failure reports

Any failing test run can be filed as a GitHub issue with enough data to
reproduce it without asking the reporter. The reporter is
[`scripts/report-failure.mjs`](../scripts/report-failure.mjs).

## Format

Each issue uses the title

```text
[failure-report][<kind>] <name> [fp:<fingerprint>]
```

and a hidden HTML marker `<!-- dialysis-failure-fp:<fingerprint> -->` at the
top of the body. The fingerprint is a stable SHA-256 prefix over:

- test kind (`ci`, `fuzz`, `e2e`, `tui`, `unit`, `tla`, `lean`, …),
- test/step name,
- fuzz seed range or seed,
- the exact command line.

The commit is deliberately left out of the fingerprint so repeated failures of
the same test update one issue instead of opening a new one per commit. Set
`DIALYSIS_FP_BY_COMMIT=1` if you want per-commit issues instead.

The issue body contains:

| Section | Contents |
|---|---|
| Header | Kind, test name, fingerprint, commit SHA, workflow run link, OS/arch, UTC date |
| Reproduction | Exact command and, when applicable, the `DIALYSIS_FUZZ_SEEDS=<seed>` invocation, seed, exit code |
| Environment | Platform, commit, shell, Node version, workflow name |
| Artifacts | Paths or GitHub Actions artifact names (CI logs, rendered TUI/terminal captures, test output) |
| Log tail | Last 120 lines of captured output |
| How to reproduce | Copy-pasteable steps: install Blood, clone at the commit, run the command |

When an open issue with the same fingerprint exists, the new report is added as
a comment to that issue; otherwise a new issue labeled `failure-report` and
`ci-failure` is opened.

## When it runs

- `.github/workflows/ci.yml` — on any failure of the PR/push workflow; uploads
  `ci-logs` and files or updates an issue with the command, seed range, and
  artifact name.
- `.github/workflows/failure-report.yml` — nightly (03:00 UTC) and on manual
  dispatch; runs the deep seeded fuzz sweep (`DIALYSIS_FUZZ_SEEDS=0:64` by
  default) and the e2e/PTY suite, then files or updates an issue on failure.
- Locally, call the script directly:

```sh
node scripts/report-failure.mjs \
  --kind fuzz --name "path validator fuzz" \
  --command "DIALYSIS_FUZZ_SEEDS=3:16 ./scripts/fuzz.sh" \
  --seed 3:16 --exit-code 1 --log /tmp/fuzz.log \
  --artifact "render: /tmp/tui-capture.txt"

# Preview without touching GitHub
node scripts/report-failure.mjs --dry-run --kind e2e --name e2e \
  --command "./scripts/e2e.sh" --exit-code 1 --log /tmp/e2e.log
```

The script uses the `gh` CLI. In CI it is given `GH_TOKEN` from
`secrets.GITHUB_TOKEN` with `issues: write` permission; locally set `GH_TOKEN`
(or run `gh auth login`). Without a token it prints the report JSON to stdout
instead of calling GitHub.

## Reproducing from an issue

Every issue ends with a "How to reproduce from this issue" block. The generic
shape is:

```sh
curl -fsSL https://raw.githubusercontent.com/anomalyco/blood/HEAD/tools/install/install.sh | sh -s -- --version <pin from package.lock>
export PATH="$HOME/.blood/bin:$PATH"
git clone https://github.com/irfndi/dialysis-blood.git
cd dialysis-blood
git checkout <commit-from-issue>
./scripts/with-pinned-blood.sh pkg fetch
<exact command from the issue>
```

The toolchain version is the first `refs/tags/vX.Y.Z` in `package.lock`; see
“Build from source” in the README. `scripts/with-pinned-blood.sh` prints the
exact install command when the pinned binary is missing.

For fuzz failures, use the seed printed in the issue:

```sh
DIALYSIS_FUZZ_SEEDS=3:16 ./scripts/fuzz.sh
# or a single seed:
blood test -k "property fuzz" --seed 3
```

To inspect the failing case directly, run the specific Blood test with
`--show-output`, or re-run `./scripts/e2e.sh` with `DIALYSIS_BIN` set to a binary
you built locally. The e2e script prints the failing assertion and leaves the
fixture path in its log; it removes the fixture on exit, so rerun with
`bash -x` if you need to inspect it mid-flight.

Attach the rendered TUI frame or terminal capture by pointing `--artifact` at
it when filing a report; CI uploads the `ci-logs`/`scheduled-fuzz-logs`
artifacts and mentions them in the issue body.
