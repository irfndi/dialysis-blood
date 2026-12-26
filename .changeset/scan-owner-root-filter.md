---
"dialysis": patch
---

Speed up category scans (`status`, TUI first frame, `clean` planning) by filtering the root-ownership and blocked-root tables to roots related to the directory being scanned before checking each child entry, instead of normalizing every entry against every root, and by passing the tables borrowed instead of cloning them per entry.
