# Agent skills 08 — independent review, round 4

Reviewed `32c3563e..4e52d600` on `ericlee4992/asc-key-upload`. The config-permission finding is resolved. One P2 remains in the log writer.

1. **P2 — An inherited `PYTHONUNBUFFERED=1` can still hide a short final write.** `scripts/testflight.sh:108` ignores the byte count returned by `out.write(masked)`. With unbuffered Python output, that call can return a partial count and the subsequent flush can succeed. In the round-three fixture, the producer exited 0 after emitting 1,034 bytes. The 1,024-byte log ended in `Upload s`, and the helper returned 0 without the unknown-result warning. The repository’s own stub suite also reproduced the consequence under this environment: the wrapper printed “upload failed (exit 0)” after the producer reported success. That message can prompt a duplicate submission. Check the returned count against the masked byte length and raise a write error on a mismatch. I verified this change in a scratch copy: both buffering modes then reported an unknown result for the truncated write and passed the complete-write control. Run the short-write regression in both modes.

## Round-three rechecks

- A valid fixture config inside a directory with search permission removed exited 1 with a lookup error. An absent config still selected the account, a valid accessible config selected the key, and a dangling config link exited 1.
- With default Python buffering, the 1,024-byte limit triggered the intended instruction to check App Store Connect before retrying. The 969-byte control retained the complete success marker in both modes.

## Verification

| Check | Result |
| --- | --- |
| `scripts/test-testflight-auth.sh` | 46/46 passed, exit 0 |
| `scripts/hooks/test-after-testflight-upload.sh` | 25/25 passed, exit 0 |
| `scripts/test-release-sync-check.sh` | 30/30 passed, exit 0 |
| `bash -n scripts/testflight.sh` and `git diff --check 32c3563e..4e52d600` | Both exited 0 |
| `scripts/testflight.sh auth` | API-key mode, exit 0 |
| Supplemental auth suite with `PYTHONUNBUFFERED=1` | 45/46 passed, exit 1. Only the short-write diagnostic assertion failed. |

**Verified** — Independent probes used synthetic credentials, a local producer and a per-process file-size limit. Evidence is under `/tmp/wt-auth08d-review.RkAtWG/`.

**Not verified independently** — The ticket records a successful local signed export. This round performed no real archive, export or upload.

**Known flaky** — No intermittent failures observed.

Verdict: not clear
