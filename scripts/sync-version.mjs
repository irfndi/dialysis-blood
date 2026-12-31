#!/usr/bin/env node
// Keep every version literal in sync with package.json after `changeset version`.
//   node scripts/sync-version.mjs          rewrite owned literals
//   node scripts/sync-version.mjs --check  fail if any owned literal or doc drifted
import { readFileSync, writeFileSync } from "node:fs";

const check = process.argv.includes("--check");
const pkg = JSON.parse(readFileSync("package.json", "utf8"));
const version = pkg.version;
const drift = [];
const missing = [];

function expected(file, pattern, replacement) {
  const before = readFileSync(file, "utf8");
  pattern.lastIndex = 0;
  if (!pattern.test(before)) {
    missing.push(`${file}: no literal matched ${pattern}`);
    return before;
  }
  pattern.lastIndex = 0;
  return before.replace(pattern, replacement);
}

function sync(file, pattern, replacement) {
  const before = readFileSync(file, "utf8");
  const after = expected(file, pattern, replacement);
  if (after === before) return;
  if (check) drift.push(file);
  else writeFileSync(file, after);
}

sync("package.blood", /(^\s*version:\s*")[^"]*(")/m, `$1${version}$2`);
sync("src/main.blood", /(^const VERSION: str = ")[^"]*(")/m, `$1${version}$2`);
sync("README.md", /(version-)[^-\s"]+(-38bdf8)/, `$1v${version}$2`);
sync("README.md", /(alt="Version v)[^"]*(")/, `$1${version}$2`);
sync("README.md", /(Current version is \*\*)[^*]+(\*\*)/, `$1${version}$2`);
sync("README.md", /(Supported release assets for \*\*v)[0-9.]+(\*\*)/, `$1${version}$2`);
sync("README.md", /(sh -s -- --version v)[0-9.]+( --prefix)/, `$1${version}$2`);
sync("README.md", /(supported by v)[0-9.]+(\.)/, `$1${version}$2`);
sync("README.md", /(scripts\/update-packaging\.sh (?:--check )?v)[0-9.]+/g, `$1${version}`);
sync("README.md", /(git commit -m "dialysis )[0-9.]+(")/, `$1${version}$2`);
sync("README.md", /(print `mole )[^ ]+( \(Dialysis)/, `$1${version}$2`);
sync("README.md", /(prints `bleachbit )[^ ]+( \(Dialysis)/, `$1${version}$2`);
sync("README.md", /(not shipped for v)[0-9.]+( —)/, `$1${version}$2`);
sync("assets/banner.svg", /(>v)[0-9.]+( · Linux)/, `$1${version}$2`);

const lockRef = readFileSync("package.lock", "utf8").match(/refs\/tags\/v([0-9]+\.[0-9]+\.[0-9]+)/);
if (!lockRef) {
  missing.push("package.lock: no refs/tags/vX pin found");
} else {
  sync("README.md", /(The checked-in `package\.lock` is current for Blood )[0-9]+(?:\.[0-9]+)*/, `$1${lockRef[1]}`);
  sync("README.md", /(Requires the pinned Blood toolchain, \*\*v)[0-9]+\.[0-9]+\.[0-9]+(\*\*)/, `$1${lockRef[1]}$2`);
  sync("README.md", /(The toolchain is pinned to Blood \*\*v)[0-9]+\.[0-9]+\.[0-9]+(\*\*)/, `$1${lockRef[1]}$2`);
  sync("README.md", /(sh install\.sh --version )[0-9]+\.[0-9]+\.[0-9]+/g, `$1${lockRef[1]}`);
}

const doc = readFileSync("docs/agent-usage.md", "utf8");
const scheduleSrc = readFileSync("src/schedule.blood", "utf8");
const embedded = scheduleSrc.match(/pub const AGENT_DOC: str = """\n([\s\S]*?)\n"""/);
if (!embedded) {
  missing.push("src/schedule.blood: AGENT_DOC block not found");
} else if (embedded[1] + "\n" !== doc) {
  drift.push("docs/agent-usage.md (differs from AGENT_DOC in src/schedule.blood)");
}

if (missing.length > 0) {
  for (const m of missing) console.error(`sync-version: ${m}`);
  process.exit(1);
}
if (check) {
  if (drift.length > 0) {
    for (const file of drift) console.error(`sync-version: ${file} is out of date (run node scripts/sync-version.mjs)`);
    process.exit(1);
  }
  console.log(`versions and agent doc match ${version}`);
} else {
  console.log(`synced version ${version} to package.blood, src/, README, agent doc and assets/banner.svg`);
}
