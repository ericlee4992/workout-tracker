# Agent skills 08 — independent review, round 2

Reviewed `1a609e15..dbded9dc` on `ericlee4992/asc-key-upload`. The fixes address the original malformed JSON fields, key-file symlink, and incorrect argument values. Five issues remain.

1. **P2 — A broken config link silently switches signing identity.** `scripts/testflight.sh:45` treats a failed `-e` check as an absent config. With a fixture `stacked.json` symlink pointing to a missing target, `auth` reported the Xcode account and exited 0. If a linked configuration moves or its volume is unavailable, both release commands take the account path. Distinguish a dangling link from an absent config and exit 1 for the broken setup. Test both cases.
2. **P2 — An unwritable log no longer prevents the release command from starting.** At `scripts/testflight.sh:212`, the log redirection belongs to the masking process. The producer can start even if the log cannot be opened, and line 213 retains only the producer’s status. The archive path has the same issue at line 131. With a read-only fixture log containing an earlier success marker, a harmless producer ran, the writer exited 1, and the old marker remained readable. The wrapper can consequently consult a previous attempt’s log. Open and truncate the destination successfully before starting Xcode, capture both pipeline statuses, and handle a log failure after submission as an uncertain result. Add a stub test proving an unwritable destination prevents invocation.
3. **P2 — The issuer mask depends on letter case.** `scripts/testflight.sh:83` replaces the issuer exactly as spelled in the config. A fixture diagnostic containing the same UUID in uppercase survived the filter in full when the configured UUID was lowercase. The literal spelling and full key ID were masked correctly. Match UUIDs case-insensitively and check differently cased diagnostics in the retained log and error excerpt.
4. **P2 — The classifier still gives the wrong recovery instruction for two distinguishable failures.** `scripts/testflight.sh:233` missed a fixture diagnostic reading “The request failed with HTTP status code '403'.” Conversely, line 234 classified Xcode’s local invalid-PEM diagnostic as an App Store Connect refusal. A build-settings query with an empty synthetic key reproduced that diagnostic and exited 78 before project processing. The wrapper would direct the user to change the key’s role for a local file-format problem. Recognize quoted HTTP refusal codes and distinguish local credential parsing from remote rejection. Add one regression for each.
5. **P2 — The archive tests can pass using the preceding upload’s arguments.** `scripts/test-testflight-auth.sh:39` reuses `STUB_ARGS` across calls. The archive checks at lines 76 and 96 do not require a fresh invocation, and `no_ids` treats a missing log as a successful negative match. In a scratch mutation, I made archive stop before calling the stub. All 34 checks still passed, even though grep reported that the archive log did not exist. Clear or allocate fresh capture files per invocation, require the expected invocation and log to exist, and assert the expected post-stub archive-check failure.

## Verification

| Prescribed check | Result |
| --- | --- |
| `scripts/test-testflight-auth.sh` | 34/34 passed, exit 0 |
| `scripts/hooks/test-after-testflight-upload.sh` | 25/25 passed, exit 0 |
| `scripts/test-release-sync-check.sh` | 30/30 passed, exit 0 |
| `bash -n scripts/testflight.sh` | Exit 0 |
| `scripts/testflight.sh auth` | API-key mode, exit 0 |

**Verified** — Numeric, null, empty and multiline key settings and a multiline issuer exited 1. Regular fixture keys at 400 and 600 passed. A 644 file, missing key, and symlink to a 600 key exited 1 without displaying the complete key ID. The classifier recognized the HTTP/1.1 401 fixture and left the ordinary compiler error and build 1403 on the generic failure path. Independently removing the issuer argument, changing the key ID, removing archive auth arguments, or disabling masking each made the stub suite exit 1. Probe artifacts are under `/tmp/wt-auth08b-review.QxSLtR/`. The separate diff whitespace check reported a trailing blank line at the end of the ticket.

**Not verified independently** — The ticket records a successful live, upload-free signed export with the new Admin key. This review used fixture credentials for probes and performed no real archive, export or upload.

**Known flaky** — No intermittent failures in the prescribed checks.

Verdict: not clear
