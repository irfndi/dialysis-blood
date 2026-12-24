---
"dialysis": minor
---

Wave 3 coverage closure for non-BleachBit corpora:

- `find` adds `similar-images`, `similar-videos`, `same-music`, `bad-extensions`, `video-optimizer` and `exif-remover` as read-only Czkawka-compatible tools (sampled content fingerprints, ID3 tags, magic-byte checks, MP4 bitrate sizing and EXIF detection).
- `analyze --interactive` gains dua-style mark/delete (`m N`, `u N`, `d`) routed through the safety validator to Trash.
- `status` adds read-only startup apps, services and `/proc` processes sections.
- `uninstall --orphans` adds the Pearcleaner reverse-path lookup, matching leftover-map entries against installed apps and routing removals to Trash.
- Windows imprint: installer cache and NVIDIA driver installers documented as report-only `report.windows` partials, and BCUninstaller firewall/audio/tracing/heap registry scanners excluded with report-only key coverage under `windows privacy`.
- Coverage matrix refreshed (overall actionable 87.7%, only BleachBit rows remain missing) and TODO updated.
