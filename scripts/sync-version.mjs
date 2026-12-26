#!/usr/bin/env node
// Keep every version literal in sync with package.json after `changeset version`.
import { readFileSync, writeFileSync } from "node:fs";

const pkg = JSON.parse(readFileSync("package.json", "utf8"));
const version = pkg.version;

function sync(file, pattern, replacement) {
  const before = readFileSync(file, "utf8");
  if (!before.match(pattern)) {
    throw new Error(`sync-version: no version literal matched in ${file}`);
  }
  const after = before.replace(pattern, replacement);
  if (after !== before) {
    writeFileSync(file, after);
  }
}

sync("package.blood", /(^\s*version:\s*")[^"]*(")/m, `$1${version}$2`);
sync("src/main.blood", /(^const VERSION: str = ")[^"]*(")/m, `$1${version}$2`);
sync("src/main.blood", /(@cli\.Command\(name: "dialysis", version: ")[^"]*(",)/, `$1${version}$2`);
sync("src/commands.blood", /(\bversion: ")[^"]*("\.clone\(\),)/g, `$1${version}$2`);
sync("src/cleaner.blood", /(\bversion: ")[^"]*(")/g, `$1${version}$2`);
sync("README.md", /(version-)[^-\s"]+(-38bdf8)/, `$1v${version}$2`);
sync("README.md", /(alt="Version v)[^"]*(")/, `$1${version}$2`);
sync("assets/banner.svg", /(>v)[0-9.]+( · Linux)/, `$1${version}$2`);

console.log(`synced version ${version} to package.blood, src/, README badge and assets/banner.svg`);
