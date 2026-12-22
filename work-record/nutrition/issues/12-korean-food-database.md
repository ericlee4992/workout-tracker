# N12 — Korean food database (식품영양성분DB) for barcodes and search

Type: feature
Status: **done — Codex clear (round 4), merged into `main` and server deployed 2026-11-13**; **uploaded in TestFlight 0.2.0 (13)** 2026-11-13 (`work-record/release/0.2.0-build-13.md`)
Blocked by: R
Implementer: Claude; Reviewer: Codex (visible Orca terminal), to "clear".
Branch (when built): `ericlee4992/nutrition-12-korean-db` off `main`.
Spec: [nutrition](../spec.md). Decisions: D72 (barcodes: Open Food Facts first, USDA fallback) — extended here.
Builds on: [N8](08-barcode-and-search.md) (`server/src/food.ts`, `Domain/FoodDatabase.swift`, the lookup screens).

## Goal

People in Korea get proper results: Korean name searches find Korean foods and dishes, and Korean barcodes that Open
Food Facts names but has no numbers for still open with official nutrition.

## Why

N8's live check found popular Korean products in Open Food Facts (Shin Ramyun, Buldak), but its coverage of less
common products is thin, and a search typed in Korean goes to USDA, which mostly finds nothing. The Ministry of Food
and Drug Safety's 식품영양성분DB has nutrition for ~16,000+ processed foods (plus dishes), keyed by food code and the
product report number (품목제조보고번호).

## What the sources give (2026-11-11, from their listings — confirm with the real key)

- **식품의약품안전처_식품영양성분DB정보** ([data.go.kr 15127578](https://www.data.go.kr/data/15127578/openapi.do)): food name,
  category, food code, nutrient basis amount, energy, carbohydrate, protein, fat, sugars, sodium, …, report number,
  maker, imported, origin. **No barcode field is listed** — it cannot be looked up by a barcode on its own.
- **바코드연계제품정보 C005** ([식품안전나라](https://www.foodsafetykorea.go.kr/api/openApiInfo.do?menu_grp=MENU_GRP31&menu_no=661&show_cnt=10&start_idx=1&svc_no=C005)):
  barcode → product name, maker, report number; no nutrition. Third-party notes say it stopped being updated around
  2018 and answers over http only. A separate key from a separate site.

## Scope (the user's choice, 2026-11-11: 식품영양성분DB first; C005 only if the coverage check shows it is needed)

- **Key:** the user's data.go.kr service key for 식품영양성분DB (received 2026-11-11) is kept on the Mac in
  `~/.config/workouttracker/mfds.env` (`MFDS_API_KEY=`, mode 600, outside the repo). For the coverage and live checks
  copy it into the git-ignored `server/.dev.vars` and delete that after; never print it. At release the user sets the
  Worker secret `MFDS_API_KEY` (`npx wrangler secret put`, in a Terminal window) — never in chat or the repo.
- **Korean search:** a query containing Hangul goes to 식품영양성분DB (processed foods and dishes) instead of USDA;
  normalised to N8's food shape (per 100 g/ml by the DB's basis amount; its serving when given), cached and limited
  as N8's search, credited (the source's required attribution — check its licence, e.g. 공공누리 type).
- **Korean barcodes** (GS1 Korea prefix `880`): Open Food Facts first as now. When it has the product's **name** but
  no usable nutrition (or none at all after USDA), search 식품영양성분DB by that name and maker and show the best
  candidates as **"Is this it?"** — the user confirms one before it is logged (a name match can be the wrong product
  or size; never logged silently). The confirmed food is kept on the phone with the barcode (N8's `SavedFood`), so the
  next scan opens it at once. Sharing confirmed matches between users: out of scope.
- **Not found** stays N8's: Scan the label (reads Korean labels) or Manual Add.

## Step 1 — coverage check (before building)

With the key: ~20 real Korean barcodes (a mix of popular and less common products, recent and older). For each:
Open Food Facts found with nutrition / name only / not at all; 식품영양성분DB found by name (and was the top
candidate right?). Recorded here. Decide from it:
- whether C005 (barcode → exact report number) is worth a second key — only if many barcodes are unknown to Open Food
  Facts and C005 actually knows them;
- the candidate matching rule (name + maker, size).

## Acceptance

1. Server tests: Hangul routing, normalisation (basis amount, units, missing vs invalid values as N8's bounds),
   candidate search, cache, limit, missing key (search falls back to USDA / says unavailable; barcodes unaffected).
2. App: "Is this it?" confirm flow (UI tests with the fixture: a match, no match, offline), credit shown, a confirmed
   food reopens offline.
3. Coverage check and a live check recorded here; Codex clear.

## Progress

**2026-11-12 — Step 1 coverage check done (branch `ericlee4992/nutrition-12-korean-db` off `main` `f56bf476`); waiting
on the user's scope decisions (below) before any code.** The key was read at run time from `~/.config/workouttracker/mfds.env`
by a throwaway script in `/tmp` (never printed; `server/.dev.vars` was not needed and does not exist). Raw outputs:
`/tmp/n12data/` (local, not kept).

### The API (식품영양성분DB정보, data.go.kr 15127578), confirmed with the key

- `GET https://apis.data.go.kr/1471000/FoodNtrCpntDbInfo03/getFoodNtrCpntDbInq03?serviceKey=…&type=json&pageNo&numOfRows`
  + filters `FOOD_NM_KR` (substring match), `MAKER_NM`, `ITEM_REPORT_NO` (prefix match — filter exactly ourselves;
  the field can hold several numbers joined by `/`), `DB_CLASS_NM` (`품목대표` / `상용제품`), `FOOD_CAT1_NM`,
  `RESEARCH_YMD`, `UPDATE_DATE`. The key goes in the URL (no header option) — never log URLs.
- Reply `{header: {resultCode: "00"}, body: {totalCount, items: [...]}}`; every value a string, numbers with
  thousands commas (`"2,117.000"`), missing values `""`. ~3.5 KB per row (157 nutrient fields).
- Fields we need: `FOOD_NM_KR`, `MAKER_NM`, `DB_GRP_CM/NM` (`D` 음식, `P` 가공식품, `R1` 원재료성), `SERVING_SIZE`
  = the basis (`100g` / `100mL`), `AMT_NUM1` kcal, `AMT_NUM3` protein, `AMT_NUM4` fat, `AMT_NUM6` carbs, `AMT_NUM7`
  sugars, `AMT_NUM8` fibre, `AMT_NUM13` sodium mg, `AMT_NUM24` saturated fat, `NUTRI_AMOUNT_SERVING` (1회 섭취참고량,
  often a category text like "유탕면(봉지)120g"), `Z10500` (식품중량: package / dish weight, e.g. "400.000g"),
  `ITEM_REPORT_NO`, `SUB_REF_NAME` (출처: 식품의약품안전처, 국립식량과학원, …), `FOOD_CD`.
- Size: 347,334 rows — 9,235 `품목대표` (dishes, raw foods, generic processed foods) and 338,099 `상용제품`
  (brand products and restaurant-chain items).
- Speed: 1.4–12 s per call (most 2–6 s) — sometimes over N8's 8 s upstream timeout.
- Order: fixed internal order (dishes, then products, then raw foods), not relevance: "바나나" has 1,871 matches and
  "바나나, 생것" is on the last page. With `DB_CLASS_NM=품목대표` it is among 14 results.
- Licence: 이용허락범위 **제한 없음** (no restriction), free. Credit still planned ("식품의약품안전처 식품영양성분DB").
- Limits: development account 10,000 calls/day (auto-approved); the **operating account needs 심의승인** (a review,
  requested by registering the app as a 활용사례) — the user's step before release if more traffic is needed.
- Data quirks: duplicates (the same dish from several survey years); restaurant-chain rows often give kcal, protein
  and sodium but blank fat/carbs; some dishes per 100 mL; the raw egg is "달걀", not "계란".

### Searches (Korean)

Dishes (김치찌개 401, 비빔밥 817, 떡볶이 2,907, 김밥 3,099), products (불닭볶음면 50, 새우깡 19, 허니버터칩 9,
바나나맛우유 11, 초코파이 202, 비비고 430) and raw foods (with 품목대표: 바나나, 사과, 삼겹살, 우유) are all well
covered, with sensible numbers. Weak spots: generic words match many dishes first (닭가슴살 → sandwiches); raw
ingredients need the 품목대표 filter or our own ranking.

### Barcodes (20 real Korean codes; Open Food Facts, C005 via its public sample key, then this DB)

- Open Food Facts holds only **6,457** products with an `880` code (C005 lists ~260,000 barcode rows). Its most-scanned
  ones: 92 of 100 with nutrition; its least-scanned / newest: ~65 with nutrition, ~20–25 name only, ~11 nothing.
- Its names for Korean products are almost all **English or French** ("Original Onion Ring", "Ottogi Korea Pancake
  Mix"), and this DB matches Korean names only: **searching this DB by the Open Food Facts name found 0 of 11** products
  that lacked nutrition there.
- 6 popular (Shin Ramyun, Buldak, Pepero, Jin Ramen, …): Open Food Facts had nutrition for all 6.
- 7 with weak entries: 3 had nutrition by now; 4 name only — C005 knew 3 of the 4, and this DB had the exact product
  by C005's report number for 1 (양파링 오리지널).
- 7 not in Open Food Facts (taken from C005's own sample list, so older, mostly discontinued products): this DB had 1
  (매일맛있는진간장골드).
- Net: of 11 barcodes with no nutrition in Open Food Facts, this DB rescued **2 (only through C005)**, 0 by name.
- C005: barcode → Korean name, maker, report number; last modified **2020-08-13**; 5 of 13 modern products tested
  were missing from it; separate key from 식품안전나라 (sample key: 5 rows a call).

### The user's Chrome tabs (2026-11-12; read through Chrome's tab list — agent-desktop lacks Accessibility permission)

| Tab | Useful? |
|---|---|
| 식품의약품안전처_식품영양성분DB정보 (15127578) | Yes — the API above, the main source |
| 전국통합식품영양성분정보(음식) 표준데이터 (15100070) | Yes, as a whole-file download (CSV/JSON) of the dishes, or its own API (up to 1,000 rows a page; separate 활용신청, auto-approved). Licence to confirm |
| 전국통합식품영양성분정보(가공식품) 표준데이터 (15100066) | Same, for processed foods (updated 2026-11-05) |
| K-FIND 식품영양성분 데이터베이스 OpenAPI page | A hub linking the same datasets (plus 원재료성식품 and 국가표준식품성분표); its "영양성분 DB 내려받기" is the official full download |
| 바코드연계제품정보 C005 | Only for barcode → report number; frozen since 2020; small gain (above) |
| 식품안전나라 main page | No (portal home) |
| 가공식품 품목별 영양성분 DB_20221231 (15112364) | No — 720 rows, one-off 2022, 공공누리 제4유형 (no commercial use, no changes) |

### Other Korean sources (searched 2026-11-12, after the user asked for more)

| Source | What it gives | Verdict |
|---|---|---|
| **HACCP 제품이미지 및 포장지표기정보** (data.go.kr 15033307, 한국식품안전관리인증원; `apis.data.go.kr/B553748/CertImgListServiceV3/getCertImgListServiceV3`) | Per HACCP-certified product: **barcode**, Korean name, report number, maker, capacity, the label's nutrition (`nutrient`, one text field), allergens, ingredients, package images; since 2017, "real time"; licence 제한 없음; dev and operating accounts both auto-approved | **Most promising for barcodes.** No barcode filter (name, report number, maker, type only), so barcodes would need a copy kept on our server, refreshed regularly. Not yet tested: the user's key is not registered for it (`SERVICE_KEY_IS_NOT_REGISTERED_ERROR`) — needs a one-click 활용신청 on data.go.kr. To check then: row count, how many 880 products, the `nutrient` text format |
| **푸드QR 정보 서비스** (15143798, `apis.data.go.kr/1471000/FoodQrInfoService02`, 11 operations) | **Barcode filter** (`brcd_no`) everywhere; structured label nutrition (nutrient name, amount, unit, per-serving and total amounts) | Good shape, tiny reach: under 0.1% of foods carried Food QR (2025 National Assembly audit). Key not registered either. A cheap extra fallback at most |
| 유통바코드 I2570 (식품안전나라) | barcode → name, report number | No: 53,245 rows loaded 2015, lacks Shin Ramyun |
| 식품 회수·판매중지 정보 (15074318) | Recalls with **barcode**, reason, grade, photo | Optional idea: warn when a scanned product is recalled. Out of N12's scope |
| 조리식품의 레시피 DB (15060073) | ~Korean home recipes with weight per serving, kcal, carbs, protein, fat, sodium; 제한 없음 | Optional: home dishes per serving; the main DB's dishes already cover most |
| 원재료성식품 표준데이터 (15100065) | Raw foods as a file download | Goes with the 15100066/15100070 files if we build the representative items in |
| 농진청 메뉴젠 음식별 영양성분 (15143461) | Dishes by ingredient | No: 공공누리 제4유형 (no commercial use, no changes) |
| 전국건강기능식품영양성분 표준데이터 (15155983) | Health-supplement nutrition | Low priority (most protein powders are ordinary foods here) |

### HACCP and Food QR, tested with the key (2026-11-12, after the user's 활용신청)

The same data.go.kr key works for both once applied for (one key, three services). Both lists downloaded in full
(HACCP 147 pages of 100, ~1.5 s each; Food QR 27 pages).
- **HACCP** (`CertImgListServiceV3`): 14,653 products (11,427 식품, 3,226 축산물). The `barcode` field is often
  "알수없음"; **5,194 valid unique barcodes** (5,157 with `880`), **3,445 of them with label numbers** in `nutrient`.
  `nutrient` is free text in varying forms ("열량 187kcal,나트륨 23.41mg,…"; "1회 제공량 기준(…) : 열량(kcal) 515kcal,
  …"; "100g당/총 내용량 300g 열량 80kcal, 나트륨 0% 0mg, …") — its basis (per serving, per 100 g, per package) must
  be parsed and a row skipped when unclear. Keys absent when empty. No barcode filter (a `barcode=` parameter is
  ignored), so barcodes need a server-side copy (refresh: 147 calls).
- **Food QR** (`FoodQrInfoService02`): 2,653 products, **2,324 valid barcodes**; `getFoodQrProdNsd02?brcd_no=` (the
  barcode as 14 digits with a leading 0) gives clean rows per nutrient (`NIRWMT_NM` 열량/나트륨/탄수화물/…, `CTA`,
  `IGRD_UCD`, basis `NTRTN_INDCT_TCT` + unit) — usable live, 2–4 s.
- Together **7,491 distinct barcodes** (27 in both). Overlap with ~240 Open Food Facts Korean codes sampled: 16
  (HACCP), 1 (Food QR) — mostly products Open Food Facts lacks; it has 6,457 Korean codes.
- The 20-code test: HACCP knew 4 (신라면, 까르보불닭볶음면, 양파링, 부침가루), all with numbers; Food QR 0. Of the 11
  without nutrition in Open Food Facts, HACCP filled **2** (양파링, 부침가루) directly by barcode.
- Licences: both 제한 없음. Operating approval: HACCP automatic; Food QR and 식품영양성분DB by review (심의승인).

### Bridge: barcode → report number → 식품영양성분DB (2026-11-12, the user's question)

식품영양성분DB has no barcode; its product key is `ITEM_REPORT_NO`. HACCP rows carry `prdlstReportNo` beside the
barcode (5,663 barcode rows with one), Food QR has `IMRPT_NO` (`getFoodQrProdMnfInfo02`), C005 `PRDLST_REPORT_NO`.
Sample of 80 HACCP barcodes, looked up by report number with an exact match on our side (the API's filter is a
prefix match; the field can list several numbers joined by `/`):
- of 50 **without** label numbers in HACCP: **8 found** (16%; e.g. 치킨브레스트햄, 오뚜기 바삭김말이, 동원훈제연어슬라이스)
  → roughly 300 more barcodes with numbers;
- of 30 **with** label numbers: **16 found** (53%) — for those, the DB's clean per-100 numbers can replace parsing
  HACCP's text.
C005 is the largest bridge (~260,000 barcode rows, frozen 2020, direct barcode lookup, its own key from 식품안전나라);
earlier it rescued 2 of 11. Worth re-testing with a real key now that the bridge is the plan.

### C005 with the user's own key (2026-11-12)

The user added `FOODSAFETY_API_KEY` (식품안전나라) to `~/.config/workouttracker/mfds.env` (mode 600) through a Terminal
prompt that hid it; it works (`https://openapi.foodsafetykorea.go.kr/api/<key>/C005/json/1/20/BAR_CD=<code>` — the key
is in the URL path: never log URLs). Test on 176 Korean (`880`) codes taken from Open Food Facts (76 without nutrition
there — several are cosmetics, so not foods — and 100 with):
- C005 knew 14 of the 76 and 21 of the 100; 9 calls answered `INFO-500` (server error; not retried).
- Through C005's report number, 식품영양성분DB had the exact product for 5 of the 76 (육개장, 청정원쇠고기볶음고추장,
  양파링 오리지널, 지도표재래식성경식탁김, 옛날고추맛기름) and 11 of the 100.
- HACCP label numbers: 3 of the 76; Food QR: 0.
- **All Korean sources together gave numbers for 7 of the 76** Open Food Facts gaps (~9%); 4 of the 7 only through C005.
Conclusion: Korean barcodes stay mostly a gap whatever we add; Korean name search and the label scan carry the weight.

### Decisions (asked 2026-11-12; answered — D86)

1. Search architecture: live API only (slow, poor order) / **the 9,235 representative items built into the server
   from the download (instant, well ranked) + the live API for brand products** (recommended) / a full copy (heavy).
2. Barcodes: C005 is not worth a second key now (2 of 11 rescued). Instead, a Korean barcode Open Food Facts can't
   fill opens the Korean search with the name prefilled (editable, "Is this it?" confirm, saved with the barcode).
3. Restaurant rows with blank fat/carbs: hide them, or show them with the blanks as "not given" (N8 reads blank macros
   as 0).

### The user's answers (2026-11-12) → D86

- Plan: Korean name search (representative items built into the server + live API for brand products); barcodes
  through Food QR and C005 → 식품영양성분DB; no HACCP copy for now.
- Restaurant rows without fat/carbs: shown, with a "not listed by the source" note, kept as 0 (no stored-format
  change; true blanks would need a migration and Gate S).

### Build plan

1. Server: Korean search (bundled representative items + live products, ranked, cached, limited), barcode chain
   (Food QR → C005 → 식품영양성분DB), normalisation, missing-key behaviour, tests.
2. App: UI-first captures for the user (Korean results + credit, the "not listed" note, not found → Korean search
   prefilled → "Is this it?"), then wiring, unit + focused UI tests.
3. Privacy page wording (new sources) — the user approves; README.
4. Codex review to clear; merge; deploy + secrets with the user's go.

### Server built (2026-11-12, `84cc952e`)

`server/src/korean.ts` (+ `food.ts` routes, `env.ts` keys, `scripts/build-korean-foods.mjs`, `src/data/korean-foods.json`:
6,531 representative items, 668 KB, Worker 224 KB gzip in a dry-run build). Server suite **334/334** (`npx vitest run`;
new `test/korean.test.ts`, 29 tests), typecheck clean. Synonyms added after the live check: 닭가슴살 → 닭고기 가슴
(the raw breast), 프로틴 → 단백질.

**Live check** (the real services; keys copied to a temporary git-ignored `server/.dev.vars`, deleted after; output
masked for both keys), through the functions (`searchKorean`, `koreanBarcode`, `bridge`), not the deployed route:
- Searches 2.2–5.0 s, 10 results each: 바나나 → 바나나, 생것 first; 김치찌개 → 김치찌개 (1 serving 400 g), its kinds;
  신라면 → 신라면 / 컵 / 건면 / 블랙 / 툼바 with packages; 불닭볶음면 → its versions (140 g); 계란 → 달걀 rows;
  밥 → 멥쌀, 백미, 밥 …; 바나나맛우유 → per 100 ml with 200 ml packages; 로제떡볶이 → products.
- Barcodes ~5 s each (all sources at once): 7 of 8 resolved through report numbers — 양파링 오리지널, 육개장, 청정원
  쇠고기볶음고추장, 지도표재래식성경식탁김, 국탕이지 육류, 통소시지김밥, 신라면; 샘표고등어 not in 식품영양성분DB.

### App, UI-first (2026-11-12) — captures waiting for the user

**Job, state, bold element (ios-design step 1).** Barcode not found **with a product name**: the screen exists so the
user can pick the product among the foods matching its name in one tap; the eye lands on the first candidate row (top);
Scan the label steps down from the accent to the secondary style beside Manual Add (equal fallbacks). Without a name
(N8's state) the screen is unchanged. Log food: unchanged composition; a Korean search fills "More foods". Selected
food: unchanged; a note under the macros when the source leaves macros blank.

```
Cancel        Barcode            ← top bar
▮▮ 8801043036597                 ← the code, one small line (was the 108 pt disc)
Not in the database              ← title3
Is it one of these? If not, …    ← subhead
Is this it?                      ← section header
[🔍 양파링 오리지널          ]    ← editable name (Search re-asks)
┌ 양파링 오리지널          › ┐   ← BOLD: first row (name semibold, brand · cal · serving)
└ …                          ┘
Food data from Korea's …         ← credit
──────────────────────────
[ Scan the label ]  [ Manual Add ]  ← two equal secondary buttons, stacked
```

**Tells.** Same container on everything: absent (search field and list are the only surfaces). Chips: absent. All-caps
labels: absent. Middle-dot metadata: deliberate — the row's line is Log food's existing `FoodCopy.foodLine`. Accent:
absent on this state (no accent command; the list is the choice). Equal full-width blocks: the two fallback buttons,
deliberate (equal options, equal size). Website layout / empty first viewport: absent (the list starts in the first
third). Control dressed as primary: absent. Default-size-only layout: absent — AccessibilityL wraps every line, the
step scrolls (it did not before: a fixed column).

**Behaviour.** Not found with a name → the app searches the name at once; tapping a row opens it (Back returns to the
list); **logging it links the barcode** (`FoodDatabase.link`), so the next scan opens it from the phone; only opening it
links nothing. Saving a food from a search no longer clears a barcode linked earlier (`save` keeps it). The note's rule
(`FoodDatabase.macrosIncomplete`): a database food whose protein, carbs and fat explain under half its calories (≥ 20
kcal) — no stored marker, so it works for a food kept on the phone. Log food searches from one character in Korean.

**New strings (the user's decision):**
- "Is it one of these? If not, scan the label or add it by hand." (not found, with candidates)
- "Is this it?" (section header)
- "Product name" (search field placeholder)
- "No foods found by that name."
- "Food data from Korea's Ministry of Food and Drug Safety" (credit, both Korean sources)
- "Not all macros are listed for this food; they count as 0." (selected food)

**Captures** (fixture; light Default and dark AccessibilityL; `KoreanFoodUITests` capture tests, result bundle
`/tmp/n12data/ui-capture-*.xcresult`, exported PNGs `/tmp/n12data/shots/n12-*.png`): is-this-it, is-this-it-2 (scrolled),
is-this-it-no-match, search-korean, food-not-listed, food-not-listed-2. First run found the rows unpadded (text on the
row's edge); fixed (16/10 pt as Log food's rows) and retaken.

**Tests so far:** server 334/334; app build green; unit `FoodDatabaseTests` 15/15 (4 new); UI `KoreanFoodUITests` 6/6
(4 in the first run, the 2 whose test code was wrong — the Cancel id, the fixture's offline flag, a wrong expectation —
passed after the fixes; captures 2/2 after the row fix).

### Before review (2026-11-12)

- Privacy page draft (`server/src/pages.ts`, `a913fc7f`): Korea's Ministry of Food and Drug Safety named as a source
  for a Korean search and a Korean product's barcode; a barcode choice stays on the iPhone; a new line in the services
  list. **Waiting for the user's approval**; `POLICY_EFFECTIVE_DATE` is set on the deploy day. Root README updated.
- Unit plan **1,345/1,345** (`-testPlan Unit`, exit 0, `/tmp/n12data/unitplan-*.xcresult`); UI `BarcodeSearchUITests`
  **8/8** (2 workers, exit 0, `/tmp/n12data/ui-n8-*.xcresult`); server 334/334 + page tests 27/27.

```
Verified: server suite 334/334 + typecheck; live check through the functions (9 searches, 8 barcodes); app build;
  Unit plan 1,345/1,345; FoodDatabaseTests 15/15; UI KoreanFoodUITests 6/6 (incl. captures at Default and
  AccessibilityL); UI BarcodeSearchUITests 8/8
Not verified: the deployed route (deploy needs the user's go and the two Worker secrets); a real camera reading a
  Korean barcode; the full UI suite (not required: the change is confined to the food scan/search screens)
Known flaky: none seen in these runs
```

### Codex round 1 — not clear (5 findings), fixed (2026-11-12)

Report `work-record/nutrition/reviews/codex-review-n12.md` (`aa29dc51`). Fixes:
- **R1 (P2) spaces:** the live API matches a literal substring — a query with spaces is now asked as typed **and**
  unspaced, at once, merged; one form failing leaves the answer uncached without hiding the other's; the cache key is
  the query as typed (spaces collapsed, not removed). Tests: both forms, merge, separate cache entries, partial failure.
- **R2 (P2) the note:** no longer guessed from the numbers. The app reads the server's `notListed`, keeps it per food
  beside the store (`UserDefaults`, key `foodDatabaseNotListed`, by database id — written on every save of a database
  food; no stored-format change, D86) and names what is blank: "Fat isn't listed for this food; it counts as 0." /
  "Carbs and fat aren't listed …; they count as 0." (**strings changed** — for the user). Unit test covers beer
  (complete, no note), the purple potato (fat only), reopen, and a later complete save clearing it.
- **R3 (P2) identity:** Food QR and C005 rows count only when they name this barcode (8–14 digits, zero padding
  ignored); a reply whose rows all name other products is a failure (soft: not cached). Live check: real Food QR rows
  of both operations carry `BRCD_NO`. Tests: missing, numeric, other, empty codes; zero-padded C005 accepted.
- **R4 (P2) logs:** C005's code is logged only in its documented shape (`INFO-…` / `ERROR-…` + 3 digits), else
  "malformed". Test with key/URL/barcode/query sentinels.
- **R5 (P3):** `KoreanFoodUITests` added to TodayTrain (`scripts/test-plans.py`, plans regenerated; `--check` exit 0).
- Also: the privacy draft now says a Korean **search** goes to the ministry **instead of** USDA, and a Korean barcode
  there as well as Open Food Facts and USDA; the trailing blank line removed (`git diff --check` clean); a scrolled
  capture `search-korean-2` added (the credit at AccessibilityL).

Evidence after the fixes: server **337/337** + typecheck + page tests 27/27; app build-for-testing exit 0;
`FoodDatabaseTests` **15/15**; UI `KoreanFoodUITests` + `BarcodeSearchUITests` **14/14** with 2 workers, exit 0
(`/tmp/n12data/ui-r2-*.xcresult`) — the N8 not-found case Codex saw fail once in parallel passed here.

### Codex round 2 — not clear (R6–R8), fixed (2026-11-13)

- **R6 (P2):** Food QR's label foods now list the macros the label leaves out (`notListed`), as 식품영양성분DB's do; a
  label giving 0 lists nothing. Test through the route.
- **R7 (P2):** a Food QR or C005 reply holding entries that are not rows (`[null]`) is a failure (soft, not cached),
  never an empty answer. Tests for both, with valid-empty controls (cached).
- **R8 (P2):** the note's side store could disagree with a restored food and was missing from the export. **The user
  chose (2026-11-13) "Note only when found"** over storing the note in the food (a stored-format change + Gate S): the
  note shows where the food is found — a search result or a barcode answer (found or picked) opened from there — and a
  food reopened later from Recent or Saved shows its numbers only. The `UserDefaults` side store is removed; nothing is
  kept beside the store. D86 updated. UI test: logged, then reopened from the user's foods → no note.
- UI flake Codex saw (the scan button's tap lost while Today settles; app still on Today): `scanBarcode()` in both
  classes now waits for the button and taps once more if the camera has not opened (as `openLogFood` does).

Evidence: server **339/339** + typecheck; build-for-testing exit 0; `FoodDatabaseTests` **15/15**; UI
`KoreanFoodUITests` + `BarcodeSearchUITests` **14/14** with 2 workers, exit 0 (`/tmp/n12data/ui-r3-*.xcresult`).

### Codex round 3 — not clear (R9), fixed (2026-11-13)

- **R9 (P2):** 식품영양성분DB's reader now treats a reply holding entries that are not rows (`items: [null]`) as a
  failure, as R7 did for Food QR and C005: a search with nothing built in answers 502, one with built-in foods shows
  them uncached; a report-number lookup leaves the barcode miss uncached. Tests for both, with valid-empty controls.
- **The camera-entry failure, diagnosed:** reproduced on Codex's simulator WT-iPhone27 in a parallel run (BarcodeSearch
  not-found case, 00:45). An **active "Outdoor Run +1" workout** is on screen ~5 s after launch, before any tap; the
  scan button is not hittable (XCTest's hit point {-1, -1}); **Choose Cardio** appears after the tap (corrected by
  Codex round 4 from the recording's timeline — the sheet was not open before the tap). Cause not established. The same
  two cases **pass serially** on WT-iPhone27 (2/2, exit 0, `/tmp/n12data/ui-r4s-*.xcresult`) and every run on
  WT-Floodlight passes. Not N12 (no Today, workout or cardio code changed); follow-up
  [dev-speed 02](../../dev-speed/issues/02-ui-test-launch-unfinished-workout.md). The helpers now
  also wait for the scan button to hold still before tapping (harmless; not the cause).

Evidence: server **341/341** + typecheck; build-for-testing exit 0; UI on WT-iPhone27, 2 workers: **13/14**, exit 65
(the case above; `/tmp/n12data/ui-r4-*.xcresult`), then the two scan-entry cases serially **2/2**, exit 0.

```
Known flaky: BarcodeSearchUITests.testABarcodeNotFoundOffersTheLabelScanAndManualAdd and
  KoreanFoodUITests.testAKoreanBarcodeOffersIsThisItAndTheLoggedFoodOpensNextTime — on WT-iPhone27 the app can
  launch with an active Outdoor Run, so the scan button is not hittable (Codex: also serial and warm; the author's
  serial pair passed); every WT-Floodlight run passes. Cause unknown, outside N12: dev-speed 02
```

### Codex round 4 — **clear** (2026-11-13)

`work-record/nutrition/reviews/codex-review-n12.md` Round 4 (`83b0ddca`): R1–R9 resolved; server 341/341, build,
FoodDatabaseTests 15/15, plans and whitespace checks green. Reviewer UI on WT-iPhone27 12/14 (parallel), 1/2 serial,
0/1 warm — the two camera-entry cases; cleared as a separate launch/fixture issue (dev-speed 02), not certified as
green UI on that simulator. Diagnosis wording corrected above per its timeline.

**Next:** merge into `main` (done below). For the user: the captures, the strings (incl. the note's specific wording)
and the privacy wording; then deploy with the two Worker secrets (`MFDS_API_KEY`, `FOODSAFETY_API_KEY`) and
`POLICY_EFFECTIVE_DATE` set that day — only with the user's go.

### Approved and deployed (2026-11-13)

- The user approved the screens, the strings and the privacy wording ("looks good").
- Worker secrets `MFDS_API_KEY` and `FOODSAFETY_API_KEY` set by the user (a Terminal script piping the values from
  `~/.config/workouttracker/mfds.env`, never shown); `wrangler secret list` shows both.
- `POLICY_EFFECTIVE_DATE` = "November 13, 2026" (`bbba8d5b`, on `main`); `npm run deploy` from `bbba8d5b`: Worker version
  **`16f93322-b3ee-4ee7-9ef9-ccf404a61bc6`**, 225 KB gzip; no migration (none in N12), so no D1 backup.
- Checked live: `/privacy` shows the date and the Korean wording; `GET /v1/food/search` and `/v1/food/barcode/:code`
  answer 401 unsigned. **Not yet:** a signed-in Korean search / barcode through the deployed route (needs the app on
  the phone — build 13). Build 12 (TestFlight) drops the new `mfds` / `foodQR` foods as unknown: a Korean search shows
  "No more foods found", a Korean barcode "Not in the database", as before N12.
- Release: **0.2.0 (13)** (the user, 2026-11-13: "release as 0.2.0 again").

## Comments
