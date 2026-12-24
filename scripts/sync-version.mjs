#!/usr/bin/env node
// Keep package.blood's version in sync with package.json after `changeset version`.
import { readFileSync, writeFileSync } from "node:fs";
const pkg = JSON.parse(readFileSync("package.json", "utf8"));
const manifest = readFileSync("package.blood", "utf8");
const next = manifest.replace(/(^\s*version:\s*")[^"]*(")/m, `$1${pkg.version}$2`);
writeFileSync("package.blood", next);
console.log(`synced package.blood version to ${pkg.version}`);
