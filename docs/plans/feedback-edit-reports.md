# Feedback reports: edit a report after sending it, and mark up its pictures

Plan for a change to the shared feedback report pattern (`feedback/`). Item 1 comes from an Ierne Snooker report, and was moved here from that app's `docs/plans/feedback-2026-12-10.md` (item 2) because it belongs to the pattern, not to one app. Item 2 was `feedback-screenshot-marks.md`, an idea from 10 Dec 2026, merged in here on 11 Dec 2026 together with item 3, which marks the pictures of a report that has already been sent.

**Build order (11 Dec 2026):** the shared code first, then Alex, then (after review) theGolfApp, BGS and Stomper. Ierne Snooker and FamilyTree also have the pattern and get it later.

**Progress:** done. Items 1-3 are built in the shared code and in every app with the pattern: Alex (`53ef1b7`, `0c5412a`), theGolfApp (`35d26ce`), BGS (`b042c59`), Stomper (`bf357e9`), Ierne Snooker (`28727b6`) and FamilyTree (12 Dec 2026).

| Item | Report | Kind | Size |
|---|---|---|---|
| [1. Reporters can edit their own new reports](#item-1-reporters-can-edit-their-own-new-reports) | Ierne Snooker `8637c381` | idea | M |
| [2. Draw marks on report pictures](#item-2-draw-marks-on-report-pictures) | none | idea | M |
| [3. Draw marks on a sent report's pictures](#item-3-draw-marks-on-a-sent-reports-pictures) | none | idea | S |

## Item 1: Reporters can edit their own new reports

**Report:** Ierne Snooker (`ierne_snooker.feedback_reports`) `8637c381`, idea, page `feedback`, 9 Dec 2026 21:59, mrjohnpower. Its `plan_ref` points to this file. Close it in Ierne Snooker's table once this item is built and ported there.

**What was reported:** once a report is sent, its reporter can't go back and correct the text, even before it has been reviewed. It should also be possible to switch a report between Bug and Idea after sending it. The reporter asked for this in the report pattern generally, not only in one app.

**What exists today:** the server actions are `submitFeedback`, `listFeedback`, `getFeedback`, `setFeedbackStatus` and `deleteFeedback` ([feedback/server/feedback.ts](../../feedback/server/feedback.ts)). A reporter can only *delete* a `new` report ([feedback.ts:264-267](../../feedback/server/feedback.ts#L264-L267)). `setFeedbackStatus` is for reviewers and doesn't touch `description` or `kind`. In each app the Reports page shows a report read-only ([FEEDBACK_REPORT.md, Reports page](../../feedback/FEEDBACK_REPORT.md#reports-page)).

**Change:**
1. `feedback/server/feedback.ts`: new action `editFeedback { id, kind?, description? }`.
   - Allowed for the reporter while the status is `new`, and for a reviewer at any status. Otherwise the server returns 409, as for `deleteFeedback`.
   - Same limits as `submitFeedback`: kind is `bug` or `idea`, and the description is at most 5,000 characters and not empty.
   - Sets `updated_at`. Returns the report as `getFeedback` does.
2. `feedback/FEEDBACK_REPORT.md`:
   - Add `editFeedback` to the actions table with that rule.
   - Reports page: for the reporter while the report is *new*, and for reviewers always, the opened report is already in edit mode: the description is a textarea and the kind a Bug/Idea switch, saved with the dialog's own Save and Cancel. (A separate Edit button was tried first and dropped on 11 Dec 2026: the reviewer ended up with two Save buttons.)
   - Help key: `feedback.edit`.
3. Port it into each app that has the pattern (Ierne Snooker first, since it reported this, then Alex, theGolfApp, FamilyTree, BGS):
   - add the action to the app's `feedback.ts` and to its `FEEDBACK_ACTIONS`;
   - add the Edit UI to its `assets/js/pages/feedback.js` and `assets/css/feedback.css`;
   - add the help catalog entry;
   - update its API docs;
   - deploy its Edge Function and bump its `sw.js` cache.

   Nothing here is in the synced files (`feedback-report.js`, `feedback-report.css`), so `scripts/sync-ui.ps1` doesn't carry it: each app's Reports page and server need the change by hand.

**Files:** `feedback/server/feedback.ts`, `feedback/FEEDBACK_REPORT.md`. In each app: `supabase/functions/<app>-api/feedback.ts` (and `index.ts` if it lists actions), `assets/js/pages/feedback.js`, `assets/css/feedback.css`, its help catalog, its API doc, `sw.js`.

**Verify (in each app):**
- Send a test report and open it on Reports: it opens ready to edit. Change the text and switch Bug to Idea, then Save: the list shows the new text and kind.
- Once a reviewer sets it to Planned, a reporter who isn't a reviewer sees it read-only, and a direct `editFeedback` call is refused with 409.
- A reviewer can still edit it.

**Size:** M (shared server and spec), then S per app.

## Item 2: Draw marks on report pictures

**Report:** none. This is an idea from the owner. No app report is attached, so there is no report to close.

**Order:** `feedback-screenshot-form-state.md` also changes the screenshot code; whichever is built second merges with the other. Nothing in either depends on the other.

**Why:**
- The review looks at every picture and cites it as evidence ([skills/feedback-review/SKILL.md](../../skills/feedback-review/SKILL.md) step 2).
- On a busy page (a bracket, a leaderboard, a dialog full of fields), the reviewer has to guess which part of the picture the report means. Ierne Snooker `826e9e4f` was clear only because the description named the ? and × buttons.
- A circle drawn by the reporter settles that. Claude reads marks in a picture without any change to the review.
- For the automatic screenshot we can do better than a picture: we know how it lines up with the page, so we can record which element is under each mark. The reviewer then gets a pointer into the code, not just a red ring.

**What exists today:**
- `openReport` ([feedback-report.js:654](../../feedback/feedback-report.js#L654)) shows the screenshot as a thumbnail button. Tapping it only toggles `is-large`, which makes the same `<img>` taller ([feedback-report.js:750-751](../../feedback/feedback-report.js#L750-L751), [feedback-report.css:96-97](../../feedback/feedback-report.css#L96-L97)).
- Attached pictures are plain `<img>` thumbnails and can't be enlarged ([feedback-report.js:717](../../feedback/feedback-report.js#L717)).
- Pictures are JPEG data URLs made by `canvasToJpeg` ([feedback-report.js:523](../../feedback/feedback-report.js#L523)). The screenshot covers the viewport from its top left: `document.documentElement.clientWidth` × `window.innerHeight`, possibly scaled down ([feedback-report.js:561](../../feedback/feedback-report.js#L561)).
- On send, the pictures go in `images[]` and `ctx.basics` becomes `context` ([feedback-report.js:782-784](../../feedback/feedback-report.js#L782-L784)).

**Change:**

1. **Mark view.** Tapping any thumbnail, the screenshot or an attached picture, opens a mark view over the report dialog instead of toggling `is-large`. It is its own overlay (`.feedback-mark`, `--feedback-mark-z`, default 1160), so the Reports page can use it too (item 3).
   - The picture is shown as large as fits, with a `<canvas>` laid over it at the picture's own pixel size, scaled by CSS.
   - A toolbar holds **Undo**, **Clear** and **Done**, with a one-line hint: "Circle or underline what you mean."
   - Escape, or tapping outside, works like Done. Escape must close the mark view, not the whole report: check for it first in `onKey` ([feedback-report.js:631](../../feedback/feedback-report.js#L631)).
   - Thumbnails get a small pen icon so people know they can mark them. Attached thumbnails become buttons, like the screenshot's.
2. **Drawing.**
   - Use pointer events (`pointerdown/move/up`, `setPointerCapture`) on the canvas, with `touch-action: none` so drawing doesn't scroll or zoom the page on phones.
   - The pen is one bright colour (`--feedback-mark`, default `#e11d48`), round caps, and a width of about 0.6% of the picture's width (at least 4 px), so it's still clear after compression.
   - Each stroke is kept as a list of points in picture pixels. Undo drops the last stroke, Clear drops them all, and the canvas is redrawn from the list.
3. **Flattening.**
   - Keep each picture's original, unmarked data URL and its strokes.
   - On Done, draw the original plus the strokes into a canvas, run `canvasToJpeg`, and use the result as the thumbnail and the image that is sent.
   - Reopening the mark view starts from the original with the saved strokes, so Undo still works and a picture isn't compressed again on each edit.
   - Nothing changes in storage, `submitFeedback` or the database. The marks are part of the JPEG.
4. **What's under the marks (screenshot only).**
   - At capture, record the screenshot's page size (`clientWidth`, `innerHeight`) and scroll position next to `shot`.
   - On Done, take the centre of each stroke's bounding box, mapped from picture pixels back to page coordinates.
   - The report dialog covers the page, so hide the overlay for the lookup (`visibility: hidden`, read synchronously, then restore). Use `document.elementsFromPoint`, skipping the report's own elements (`SKIP_CLASSES`).
   - Record `{ tag, id, classes, text, help, where }`:
     - `classes`: the first three class names;
     - `text`: the trimmed `innerText`, up to 80 characters;
     - `help`: the nearest `data-help` key;
     - `where`: the open dialog's title or `page`, as in `fieldsIn`.
   - Skip anything inside `[data-feedback-skip]`, and never record a password field's value.
   - If the page has scrolled or changed size since the capture, record nothing; a wrong pointer is worse than none.
   - On send, add these as `context.marked` (an array, at most 10 entries) when the screenshot is included and marked. Attached pictures don't line up with the page, so they get no `marked` entries.
5. **Spec, skills and help.**
   - [feedback/FEEDBACK_REPORT.md](../../feedback/FEEDBACK_REPORT.md):
     - in "What a report holds", say that pictures may carry the reporter's marks, and add `marked` to the `context` row;
     - in Client, describe the mark view and `--feedback-mark`;
     - add help key `feedback.mark`.
   - [skills/feedback-review/SKILL.md](../../skills/feedback-review/SKILL.md):
     - add `marked` to the `context` description in step 1;
     - in step 2, say that red marks were drawn by the reporter and point at what the report is about, and that `context.marked` names the elements under them, which is the place to start looking in step 3.
   - [skills/feedback-report/SKILL.md](../../skills/feedback-report/SKILL.md): the help step lists `feedback.mark` with the other keys.
6. **Sync and apps.**
   - Run `scripts/sync-ui.ps1` to copy `feedback-report.js` and `.css` to the apps that have the pattern: Alex, theGolfApp, FamilyTree, BGS, Ierne Snooker and Stomper (check the script's list).
   - In each app, add a `feedback.mark` entry to its help catalog if it has contextual help, and bump its `sw.js` cache.

**Files:** `feedback/feedback-report.js`, `feedback/feedback-report.css`, `feedback/FEEDBACK_REPORT.md`, `skills/feedback-review/SKILL.md`, `skills/feedback-report/SKILL.md`. In each app: the synced `assets/js/components/feedback-report.js` and `assets/css/feedback-report.css` (never edited there), its help catalog and `sw.js`.

**Verify:**
- On a phone, in Ierne Snooker on Manage Comps with Edit Comp open:
  - tap the report button, then the screenshot thumbnail, and circle the × button;
  - while drawing, the page behind doesn't scroll and the report dialog doesn't close;
  - Undo removes the circle; draw it again and tap Done;
  - the thumbnail shows the circle.
- Send the report, then read the row:
  - the stored picture shows the circle;
  - `context.marked` names the close button, with its dialog's title in `where`.
- Attach a photo, mark it and send: the stored photo shows the marks, and `context.marked` has nothing from it.
- Untick "Include screenshot" after marking it: no `context.marked` is sent.
- Scroll the page behind the dialog, if the app allows that, then mark: the picture keeps its marks and `context.marked` is left out.
- On desktop, drawing works with a mouse and Escape closes only the mark view.
- Run a `feedback-review` on the test report: the plan's "What was reported" uses the marks and `context.marked`.

**Size:** M.

## Item 3: Draw marks on a sent report's pictures

**Report:** none. Asked for by the owner on 11 Dec 2026, while reviewing item 1: once a report can be edited after sending, its pictures should be markable then too.

**What exists today:** after item 1, the Reports page lets whoever may change a report edit its kind and text. Its pictures are links that open full size. Item 2's mark view works only on pictures in the report dialog, before sending.

**Change:**
1. **Shared client** (`feedback-report.js`): expose the mark view as `FeedbackReport.markPicture(src, { color }) → Promise<string|null>`, drawing in `color`. `src` is a data URL or an image URL. A URL is fetched as a blob first, so the canvas isn't tainted (Supabase storage's signed URLs allow any origin). It resolves to the marked picture as a JPEG data URL (about 100 KB, as `canvasToJpeg` makes them), or `null` when nothing was drawn.
2. **Server** (`feedback/server/feedback.ts`): `editFeedback` takes optional `images: [{ index, base64, mimeType }]`. Each replaces the stored picture at that position (0-based in `image_paths`), with the same limits as `submitFeedback` (≤ 1 MB, JPEG/PNG/WebP). The file keeps its path, `<reportId>/<n>.jpg`, and is overwritten, so the review skill's path check still holds. Same permission rule as the rest of `editFeedback`.
3. **Reports page** (each app): for whoever may change the report, each picture gets two small pen icons under it, yellow and red (changed from a **Draw on it** button on 11 Dec 2026); each opens the mark view drawing in its colour. Done puts the marked picture in place of the thumbnail; the dialog's Save sends it with `editFeedback`. Cancel leaves the stored picture as it was.
4. The marks are drawn into the stored picture: the unmarked original isn't kept. `context.marked` is not added for these marks, because the page the screenshot was taken from isn't there any more.
5. **Adding pictures** (asked for on 11 Dec 2026): while the report holds fewer than 3 pictures, the Reports page offers **Attach a picture**. The picture is compressed in the browser (`FeedbackReport.compressPicture`), can be marked with the pens before saving, and is sent on Save as `editFeedback`'s `addImages[]: { base64, mimeType }`, stored after the others as `<reportId>/<n>.jpg`.
6. Spec: the `editFeedback` row gets `images` and `addImages`; the Reports page section mentions Draw on it; help key `feedback.markSent`.

**Files:** `feedback/feedback-report.js`, `feedback/server/feedback.ts`, `feedback/FEEDBACK_REPORT.md`. In each app: `supabase/functions/<app>-api/feedback.ts`, `assets/js/pages/feedback.js` (or wherever its Reports list lives), its styles, help catalog, API doc and `sw.js`.

**Verify:**
- Open a New report of your own that has a screenshot, tap the red pen, circle something and tap Done: the thumbnail shows the circle. Save, reopen: the stored picture has it.
- Draw, then Cancel the report dialog: reopened, the picture is unchanged.
- A reporter on a Planned report sees no pens; a direct `editFeedback` call with `images` gets 409.

**Size:** S (after item 2), then S per app.
