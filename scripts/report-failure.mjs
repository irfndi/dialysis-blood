#!/usr/bin/env node
// Files or updates a GitHub issue for a failed Dialysis test run.
// Deduplicates by a stable fingerprint (kind + test name + seed + command).
// Usage:
//   node scripts/report-failure.mjs --kind e2e --name e2e --command "./scripts/e2e.sh" \
//     --exit-code 1 --log /tmp/e2e.log [--seed 3] [--artifact path] [--dry-run]
import { createHash } from "node:crypto";
import { readFileSync, existsSync, appendFileSync } from "node:fs";
import { execFileSync } from "node:child_process";

const args = process.argv.slice(2);
const opt = (name, fallback = "") => {
  const i = args.indexOf(`--${name}`);
  return i >= 0 && args[i + 1] && !args[i + 1].startsWith("--") ? args[i + 1] : fallback;
};
const flag = (name) => args.includes(`--${name}`);
const all = (name) => args.reduce((acc, a, i) => (a === `--${name}` && args[i + 1] ? [...acc, args[i + 1]] : acc), []);

const kind = opt("kind", "test");
const name = opt("name", `${kind} failure`);
const command = opt("command", "(unknown command)");
const seed = opt("seed", "");
const exitCode = opt("exit-code", "1");
const logFile = opt("log", "");
const dryRun = flag("dry-run");
const artifacts = all("artifact");

let log = "";
if (logFile && existsSync(logFile)) log = readFileSync(logFile, "utf8");
else if (!process.stdin.isTTY) {
  try { log = readFileSync(0, "utf8"); } catch { log = ""; }
}
const tail = log.split("\n").slice(-120).join("\n").trim();

const commit = process.env.GITHUB_SHA || safeGit(["rev-parse", "HEAD"]) || "unknown";
const repo = process.env.GITHUB_REPOSITORY || safeGit(["config", "--get", "remote.origin.url"]).replace(/^.*github\.com[:/]/, "").replace(/\.git$/, "");
const runUrl = process.env.GITHUB_SERVER_URL && process.env.GITHUB_RUN_ID
  ? `${process.env.GITHUB_SERVER_URL}/${repo}/actions/runs/${process.env.GITHUB_RUN_ID}`
  : "";
const osInfo = `${process.platform} ${process.arch} ${process.env.RUNNER_OS || ""}`.trim();
const fingerprint = createHash("sha256")
  .update(`${kind}\n${name}\n${seed}\n${command}\n${COMMIT_FOR_FP()}\n`)
  .digest("hex").slice(0, 16);

function COMMIT_FOR_FP() { return process.env.DIALYSIS_FP_BY_COMMIT === "1" ? commit : ""; }
function safeGit(argv) {
  try { return execFileSync("git", argv, { encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] }).trim(); } catch { return ""; }
}
function sh(argv, input) {
  return execFileSync(argv[0], argv.slice(1), { encoding: "utf8", input, env: process.env });
}

const marker = `<!-- dialysis-failure-fp:${fingerprint} -->`;
const title = `[failure-report][${kind}] ${name} [fp:${fingerprint}]`;
const body = [
  marker,
  `## Failure report: ${name}`,
  "",
  `- **Kind:** ${kind}`,
  `- **Test / target:** ${name}`,
  `- **Fingerprint:** \`${fingerprint}\``,
  `- **Commit:** \`${commit}\``,
  `- **Workflow run:** ${runUrl || "(local run)"}`,
  `- **OS / arch:** ${osInfo}`,
  `- **Date (UTC):** ${new Date().toISOString()}`,
  "",
  "### Reproduction",
  "",
  "```sh",
  command,
  "```",
  "",
  seed ? "```\nDIALYSIS_FUZZ_SEEDS=" + seed + " " + command + "\n```\n" : "",
  `Seed: \`${seed || "(none)"}\` · Exit code: \`${exitCode}\``,
  "",
  "### Environment",
  "",
  `- Platform: ${osInfo}`,
  `- Commit: ${commit}`,
  `- Shell: ${process.env.SHELL || "sh"} · Node: ${process.version}`,
  `- Workflow: ${process.env.GITHUB_WORKFLOW || "local"}`,
  "",
  "### Artifacts",
  "",
  artifacts.length ? artifacts.map((a) => `- \`${a}\``).join("\n") : "- (none attached)",
  "",
  "### Log tail",
  "",
  "```text",
  tail || "(no log captured)",
  "```",
  "",
  "### How to reproduce from this issue",
  "",
  "```sh",
  `curl -fsSL https://raw.githubusercontent.com/anomalyco/blood/HEAD/tools/install/install.sh | sh`,
  `export PATH="$HOME/.blood/bin:$PATH"`,
  `git clone https://github.com/${repo || "irfndi/dialysis-blood"}.git && cd dialysis-blood`,
  `git checkout ${commit === "unknown" ? "main" : commit}`,
  command,
  "```",
  "",
].join("\n");

if (dryRun || !process.env.GH_TOKEN && !process.env.GITHUB_TOKEN) {
  console.log(JSON.stringify({ action: dryRun ? "dry-run" : "no-token", title, fingerprint, body }, null, 2));
  process.exit(0);
}

function gh(argv, input) {
  try {
    return { ok: true, out: sh(["gh", ...argv], input) };
  } catch (e) {
    return { ok: false, out: String(e.stderr || e.message) };
  }
}

const repoArgs = repo ? ["--repo", repo] : [];
const found = gh(["issue", "list", ...repoArgs, "--state", "open", "--label", "failure-report", "--search", fingerprint, "--json", "number,title", "--limit", "10"]);
let existing = null;
if (found.ok) {
  try {
    const items = JSON.parse(found.out);
    existing = items.find((it) => it.title.includes(`[fp:${fingerprint}]`)) || null;
  } catch { existing = null; }
}
if (existing) {
  const res = gh(["issue", "comment", String(existing.number), ...repoArgs, "--body", body]);
  if (!res.ok) { console.error(res.out); process.exit(1); }
  console.log(`Updated existing issue #${existing.number} (fingerprint ${fingerprint})`);
} else {
  const res = gh(["issue", "create", ...repoArgs, "--title", title, "--label", "failure-report,ci-failure", "--body", body]);
  if (!res.ok) { console.error(res.out); process.exit(1); }
  console.log(`Created issue for fingerprint ${fingerprint}: ${res.out.trim()}`);
}
