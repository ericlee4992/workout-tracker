# 06 — "why does it say new best here" (TestFlight feedback, build 20)

Status: needs-triage
Type: research

## The report

TestFlight screenshot feedback `ABR6HX62XGwQF_e79lKz4_s`, 2026-12-03 22:20 New York, the user's own phone (iOS 27.2.1,
build 20, mid-session: the app had been open 54 minutes):

> why does it say new best here

It was in App Store Connect but in no record until the 2026-12-20 docs check. The screenshot has **not** been looked at:
`cd server && node scripts/testflight-feedback.mjs screenshot ABR6HX62XGwQF_e79lKz4_s` fetches it (the link printed on
2026-12-20 is valid to 2026-12-26; a downloaded copy falls under the 15-day clean-up).

## To find out

- Which set, exercise, machine and preset the screenshot shows, and what "New best" compared it with. Records are per
  machine, preset and load type (D36, D20), so a first heavy set on a new machine, or under a newly added preset, can be
  a best there without being the user's best at the exercise.
- Whether the mark is wrong (a bug) or right but unexplained (wording or a smaller mark). The user decides after that.
