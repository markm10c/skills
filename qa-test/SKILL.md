---
name: qa-test
description: Run an agent QA pass over a project's QA sheet on staging - drive the web, admin or app through each row, record PASS/FAIL/SKIP with notes in the sheet, and link side-by-side design and staging proof images from Google Drive. Use when asked to run, test or do an agent pass on a QA/testing sheet. Runs before QA's own first pass; it never replaces it.
---

A pre-check before QA's first pass: does the build match the sheet's rows (the UI and the main flows)? QA still does the full pass. The agent never sets STATUS or touches QA's result columns.

## Without Google Sheets or Drive tools

Check your tools first. If none can write to Google Sheets or Google Drive (e.g. in OpenCode):
- Ask for the rows TSV instead of the sheet link. Someone with Sheets access exports it.
- Skip the Sheet columns section and the upload step. Build the proof images locally and stop; give the run folder path. Whoever has the tools uploads the images and fills the sheet.

## Gather the inputs first

Ask for these one at a time. Skip any question already answered in the arguments or earlier in the conversation.

1. **Sheet:** the Google Sheet link and tab.
2. **Platforms:** web, admin and/or app, and which sections or rows (default: all the rows for those platforms).
3. **Designs:** Figma links or spec images to compare screenshots against. Default: the images in the spec.
4. **Spec changes:** has anything changed since the sheet was written (client AT feedback, Slack decisions)? If so, check the rows against those changes first, so later changes don't show up as fails.
5. **Proof folder:** a Google Drive folder link for the proof images. Default: create `<Project> agent proof` inside a `QA evidence` folder in My Drive (create that too if missing). Folders are private to whoever they are shared with.
6. **What the agent may change on staging:** default is view only. Ask whether it may place a small order (Dream Points or a staging test card only, never real card details) or create test data in admin. If yes, prefix anything it creates with "QA AI" so it is easy to find and delete.

## Logins

The agent never types passwords or completes 2FA. A person signs in once, and the agent reuses that session.

- **Web and admin:** start a separate Chrome with its own profile and remote debugging, open the staging URLs, and ask the user to sign in:
  ```bash
  open -na "Google Chrome" --args --remote-debugging-port=9222 --user-data-dir=<project>/.claude/qa-sheets/chrome-profile
  curl -s -X PUT "localhost:9222/json/new?<staging url>"
  ```
  Check the open tabs with `curl -s localhost:9222/json/list`. Drive it with Playwright attached over CDP (below).
- **App:** test on a running Android emulator (`adb devices`), with the user signed in on the staging build. iOS simulators are out of scope.
- Use staging and the approved test accounts only. Never production.

## Sheet columns

Insert three columns straight after EXPECTED, before QA's first test columns: **AGENT RESULT**, **AGENT NOTES** and **AGENT PROOF**. Use the Sheets MCP `update_spreadsheet`:
- `insertDimension` for the 3 columns, then write the headers.
- `setDataValidation` on AGENT RESULT: `ONE_OF_LIST` PASS / FAIL / SKIP, with `showCustomUi: true`.
- Three `addConditionalFormatRule` (`TEXT_EQ`) rules: PASS green, FAIL red, SKIP blue.
- Make AGENT NOTES about 280px wide.

If the columns already exist from an earlier pass, reuse them. Don't touch any other column.

## Running the pass

Delegate the testing to a subagent (one per platform section for big sheets), so screenshots don't fill the main context. Give it:
- The rows as a local TSV (`.claude/qa-sheets/<project>/rows.tsv`, exported with `get_values`; line N = sheet row N+1), plus the design images.
- **Web and admin:** drive the signed-in Chrome with Playwright (any local install), attached with `chromium.connectOverCDP('http://localhost:9222')` so it reuses the session. Never launch Playwright's bundled Chromium; Santa blocks it. Find elements with `ariaSnapshot()` and role or text locators, not screenshot pixels, and use `page.frameLocator()` for iframes such as admin previews. Take screenshots with `page.screenshot({ path: 'staging/r<row>.png' })`. Call `browser.close()` when done; it detaches and leaves Chrome open.
- **App:** drive the Android emulator with adb: `adb exec-out screencap -p > staging/r<row>.png` for screenshots, `adb exec-out uiautomator dump /dev/tty` for the element tree and its bounds, and `adb shell input tap|swipe|text` to interact. Take tap coordinates from the tree bounds, never from screenshot pixels.
- The staging data rules from input 6, and the rule never to log in or type passwords.
- **What to test:** the UI against the design and the main flows. **SKIP with a short reason:** emails, notifications, anything that takes hours or days (auto-reveal on close, scheduled jobs), statistics over many runs, rare data the environment doesn't have, and platforms outside this pass. Use existing test competitions or data first; use admin previews or simulations when real data is missing.
- **Judging:** FAIL only for clear mismatches (wrong or missing copy, missing elements, broken flows). Ignore small pixel differences. Record anything notable the rows don't cover in the final reply, not as new rows.
- **Proof:** save a staging screenshot per tested row as `staging/r<sheet row>.png` (one screenshot can serve several rows). For the design side, export the Figma frame that shows what the row checks (e.g. the FAQ block, not the whole page) to `design/<node id>.png` with the Figma `download_assets` tool; find node ids with `get_metadata`. One export can serve several rows. Use spec images only when there is no Figma frame.
- **Output:** write `agent-results.tsv` as you go (`sheet_row, result, notes, proof, design`), so a crash keeps partial results.

## Proof images and results

1. For each distinct design and staging pair in `agent-results.tsv`, join them side by side with this skill's script (uses only the macOS Swift toolchain). Name the output after the first row it serves:
   ```bash
   swift ~/.claude/skills/qa-test/side-by-side.swift design/<node id>.png staging/r<row>.png proof/r<row>.jpg
   ```
   Rows with no design image (e.g. admin flows) use the staging screenshot alone: `sips -s format jpeg -s formatOptions 75 staging/r<row>.png --out proof/r<row>.jpg`.
2. Upload each image to the proof folder with the Drive `create_file` tool (`base64Content` as a file reference, `contentMimeType: image/jpeg`, `disableConversionToGoogleType: true`, `parentId` = the folder). Keep each file's `viewUrl`.
3. Write the three agent columns: AGENT RESULT, AGENT NOTES, and AGENT PROOF as the Drive link for that row's image. SKIP rows have no proof.

## Reply

- Counts of PASS, FAIL and SKIP.
- Each FAIL in one line, with its row number. Note when a fail may be a later spec change rather than a bug.
- Anything notable outside the rows.
- What blocked the agent (logins, data, tooling).
- Side effects on staging, such as orders placed or data created.
- The sheet and proof folder links.

A full pass costs roughly $10-15 at Opus 5.5 API prices, mostly from re-reading screenshots. Splitting the run per section and using smaller screenshots both keep it down.
