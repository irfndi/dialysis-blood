---
"dialysis": minor
---

BleachBit remaining-cleaner parity:

- Add a data-driven cleaner spec table mapping BleachBit cleaner ids to Dialysis categories, markers, platforms and roots; catalog roots and the `bleachbit` alias front-end now derive from the same table.
- Teach the fail-closed scanner glob and single-file roots (for example `~/.adobe/Acrobat/*/Cache`, `~/.xine/catalog.cache`, `%LOCALAPPDATA%\Apple Computer\Safari\Cache.db`) so BleachBit path patterns are honored without broad parent deletes.
- Cover the remaining actionable BleachBit cleaners: Adobe Reader, aMSN, ChatGPT/Codex, emesene, Flash Player, GL-117, Miro, Screenlets, SmartFTP, TeamViewer, Tremulous, Vuze, Warzone 2100, Windows Media Player and Xine opt-in caches/logs; report-only privacy roots for Gwenview, RealPlayer and Winamp; macOS Safari `Metadata Cache` and a new macOS opt-in `cache.apps` category.
- Keep privacy-sensitive and registry-only cleaners report-only or excluded with a reason: `deepscan`, Paint, TortoiseSVN, WinRAR, WinZip, WordPad and Yahoo! Messenger are excluded; Windows MRU/cookies/history and macOS Safari/ChatGPT conversation data stay out of deletion.
- Update the coverage matrix and TODO (BleachBit 86 Covered, 0 Missing, 100% actionable) and extend unit and e2e tests; refresh the macOS e2e fixture expectation for the `t3code-v2` Application Support cache (pre-existing red test on main).
