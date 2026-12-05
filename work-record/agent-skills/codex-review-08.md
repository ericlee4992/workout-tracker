# Agent skills 08 — independent review, round 1

Reviewed `2375d8d2..1a609e15` on `ericlee4992/asc-key-upload`. HEAD matched the remote branch tip. The key-selection and output-handling paths need fixes before relying on them for a release.

## Findings

1. **P1 — An invalid upload-key setting silently selects the Xcode account.** `scripts/testflight.sh:48` converts a present non-string value to an empty string, which line 53 accepts as account mode. With synthetic configs, a numeric key ID, JSON null, and an empty string each made `auth` report the account and exit 0. The line-based handoff also accepted an issuer with extra text after a newline. Both release commands use this loader, so a configuration mistake can change the signing identity. Use account mode only when the config or the upload-key field is absent. Validate the original JSON values and their full formats before passing them to Bash. Add cases for invalid present values and embedded newlines.
2. **P2 — Complete identifiers reach retained logs and terminal diagnostics.** `scripts/testflight.sh:107` and `:185` save Xcode’s output verbatim. With disposable credentials and a nonexistent project, Xcode’s build-settings command echoed the complete key ID, issuer ID and path in its invocation header before exiting. The wrapper also prints the full key ID in the filename on the missing-file and permissions paths (`:58–61`), both reproduced with fixtures. The error excerpts at lines 109, 198 and 209 copy raw child output to the terminal. Mask the known identifiers before writing retained logs or printing diagnostics, including paths in the script’s own errors. Preserve the original Xcode status. Test the saved log and both output streams with fixture identifiers on success and failure. This finding concerns identifiers; the shell passes the signing key by path.
3. **P2 — The refusal classifier can send the user to the wrong recovery step.** `scripts/testflight.sh:204` searches the entire log for broad terms yet misses common status-line formats. It classified the compiler diagnostic `error: cannot find 'Forbidden' in scope` as a key refusal and missed `HTTP/1.1 401 Unauthorized`. These map to exit 3 for an ordinary archive error and exit 1 for an authentication refusal. Match authentication-specific diagnostics and structured HTTP status lines. Cover both examples alongside the existing build-1403 control.
4. **P3 — The permissions check can inspect a different file from Xcode.** `scripts/testflight.sh:60` uses BSD `stat` without following a symbolic link, while the regular-file check and Xcode follow the link. A fixture link reported mode 755 while its destination was 600. Either reject symlinks explicitly or validate the resolved regular file’s mode and readability. Cover the chosen policy and retain the 400/600 check for regular files.
5. **P2 — The tests can pass with unusable authentication arguments.** `scripts/test-testflight-auth.sh:46` checks for the ID flag, and line 70 accepts a filename substring. Neither checks the issuer argument or the value following the ID flag. The archive arguments are never exercised. In a scratch copy I removed the issuer pair, supplied a wrong key ID, and removed the archive auth arguments together. All 19 checks still passed. Compare the stub’s exact flag/value pairs for both release commands, including the full fixture path, and assert the account case supplies none. Keep the stub local and add a regression for redaction of echoed arguments.

## Verification

| Check | Result |
| --- | --- |
| `scripts/test-testflight-auth.sh` | 19/19 passed, exit 0 |
| `scripts/hooks/test-after-testflight-upload.sh` | 25/25 passed, exit 0 |
| `scripts/test-release-sync-check.sh` | 30/30 passed, exit 0 |
| `/bin/bash -n scripts/testflight.sh` and `git diff --check 2375d8d2..1a609e15` | Both exited 0 |
| `scripts/testflight.sh auth` | Xcode account mode, exit 0 |

**Verified** — On macOS Bash 3.2.57, empty auth arrays expanded to zero arguments, a path containing spaces remained one argument, and the suffix expression returned four characters. A missing signing configuration inside command substitution stopped execution with exit 1. Regular fixture files at 400 and 600 were accepted and 644 was rejected. The existing expired-account upload fixture retained exit 2. The additional argument-mutation suite exited 0 despite the broken arguments. The synthetic Xcode invocation-header check exited 66 for its intentionally missing project.

**Not verified** — Live Admin-key signing and the ticket’s local signed-export acceptance check remain pending the new key. This tooling-only review used the prescribed stub suites and performed no real archive, upload or app build.

**Known flaky** — No intermittent failures in the prescribed suites.

Verdict: not clear
