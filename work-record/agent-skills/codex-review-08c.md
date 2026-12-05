# Agent skills 08 — independent review, round 3

Reviewed `dbded9dc..32c3563e` on `ericlee4992/asc-key-upload`. The five round-two reproductions now behave as requested. Two related failure cases remain.

## Findings

1. **P2 — A config lookup denied by the filesystem still selects the Xcode account.** `scripts/testflight.sh:45` uses `-e` and `-L`, both of which return false when the process lacks search permission on a parent directory. I placed a valid key configuration in a fixture directory and removed its search permission. `auth` returned 0 and reported the Xcode account. Both release commands use this same decision. Distinguish a genuine missing path from a permission error, for example by handling `FileNotFoundError` and `PermissionError` separately during the config lookup. Preserve the dangling-link check. Add a regression that expects exit 1 for the inaccessible configuration.
2. **P2 — A short final write can silently lose the upload-success marker.** At `scripts/testflight.sh:88–92`, unbuffered Python text output can accept only part of the final line and still exit 0. I exercised `run_xcodebuild` with a harmless producer, a writable fixture log, and a 1,024-byte file-size limit. The producer exited 0 and emitted 1,034 bytes ending in `Upload succeeded.`. The log stopped at `Upload s`. The wrapper recorded producer status 0 and issued no unknown-result warning. The upload caller at line 233 would miss the marker and report failure, inviting a retry of a potentially completed submission. Use a writer that guarantees complete writes or reports an error on flush. Add a regression that crosses the limit on the final line and requires the “check App Store Connect” diagnostic. Update `docs/DEVELOPMENT.md:298` to distinguish a log-open failure before launch from a write failure after launch.

## Round-two rechecks

- An absent fixture config selected the account. A dangling config symlink exited 1.
- A read-only log containing an old success marker exited 1 before the stub started. A writable log discarded the old marker and preserved producer status 17. A writer that explicitly returned a failure after the producer started triggered the unknown-result warning.
- The log filter masked synthetic key and issuer identifiers across uppercase, lowercase and mixed-case output.
- A quoted HTTP 403 and an HTTP/1.1 401 took the refusal path (exit 3). A local invalid-PEM diagnostic took the key-file path (exit 1). The compiler error mentioning “Forbidden” and the build-1403 diagnostic remained ordinary failures.
- Making the archive branch stop before invoking its stub caused six assertions to fail and the auth suite to exit 1. Independently removing the mask, log preflight, dangling-link check or local-key classifier also made the suite fail.

## Verification

| Prescribed check | Result |
| --- | --- |
| `scripts/test-testflight-auth.sh` | 44/44 passed, exit 0 |
| `scripts/hooks/test-after-testflight-upload.sh` | 25/25 passed, exit 0 |
| `scripts/test-release-sync-check.sh` | 30/30 passed, exit 0 |
| `bash -n scripts/testflight.sh` and `git diff --check dbded9dc..32c3563e` | Both exited 0 |
| `scripts/testflight.sh auth` | API-key mode, exit 0 |

**Verified** — Independent probes used synthetic credentials and local stubs. The short-write control retained all 969 bytes and the complete success marker. Evidence is under `/tmp/wt-auth08c-review.3CZ0Sk/`.

**Not verified independently** — The ticket records a successful local signed export with the Admin key. This tooling review performed no real archive, export or upload.

**Known flaky** — No intermittent failures observed.

Verdict: not clear
