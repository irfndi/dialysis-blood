---
"dialysis": patch
---

Test-suite cleanup and CI speedups: removed dead assertions and redundant tests, logged scheduled runs to the explicit state directory (fixing an ambient `XDG_STATE_HOME` test leak), made the PTY TUI smoke wait for the first frame and the e2e output checks SIGPIPE-safe, cached the Windows cross-link toolchain, and pinned CI's Blood install to the lockfile toolchain version.
