# Feedback reports: mark up the screenshot and attached pictures

An idea for the shared report button (`feedback/feedback-report.js`). It came from a discussion on 10 Dec 2026 about how reviewers use report pictures. Nobody reported it in an app.

| Item | Report | Kind | Size |
|---|---|---|---|
| [1. Draw marks on report pictures](#item-1-draw-marks-on-report-pictures) | none | idea | M |

Build this after [feedback-screenshot-form-state.md](feedback-screenshot-form-state.md), which also changes the screenshot code.

## Item 1: Draw marks on report pictures

**Report:** none. This is an idea from the owner. No app report is attached, so there is no report to close.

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

1. **Mark view.** Tapping any thumbnail, the screenshot or an attached picture, opens a mark view inside the report dialog instead of toggling `is-large`.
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
