# Feedback reports: screenshot misses drop-down and tick-box state

A bug in the shared report button's screenshot (`feedback/feedback-report.js`). It was found while reviewing an Ierne Snooker report, and was moved here from that app's `docs/plans/feedback-2026-12-10.md` (item 5) because the code belongs to the pattern, not to one app.

| Item | Report | Kind | Size |
|---|---|---|---|
| [1. Screenshot shows the real form state](#item-1-screenshot-shows-the-real-form-state) | none (seen in Ierne Snooker `826e9e4f`) | bug | S |

## Item 1: Screenshot shows the real form state

**Report:** none; nobody reported this. It was seen in the screenshot of Ierne Snooker report `826e9e4f` (page `admin-competitions`, 10 Dec 2026 11:56, mrjohnpower) during review. That report is about something else and is already closed.

**What was seen:**
- The automatic screenshot of Ierne Snooker's Edit Comp dialog shows Type "League" and Current unticked.
- The same report's captured fields (`context.fields`) say Type "Double-Eliminator" and Current "ticked".
- The Name text box came through correctly.

So the screenshot shows each drop-down's first option and each tick box's starting state, not what is on screen. That makes screenshots misleading for any form the reporter has changed, in every app with the pattern.

**Cause:**
- `captureScreen` ([feedback-report.js:561](../../feedback/feedback-report.js#L561)) has modern-screenshot clone `document.body`. A clone copies attributes, not live properties. So it loses a `<select>`'s `selectedIndex`, and a checkbox or radio's `checked` when that was set by script or a tap rather than by the `checked` attribute.
- Text inputs come through because the library copies `value` itself.
- `markLayout` ([feedback-report.js:364](../../feedback/feedback-report.js#L364)) and `fixClone` ([feedback-report.js:443](../../feedback/feedback-report.js#L443)) already mark live elements and fix the clone, but they don't handle form state.

**Change:**
1. In `markLayout`, set `data-fb-sel` on each `select` to its `selectedIndex`; for `select[multiple]`, record the selected indexes. Set `data-fb-checked` on each checked `input[type=checkbox|radio]`. Add these elements to `marked`.
2. In `fixClone`, apply the markers to the clone, then strip them:
   - for a select, put the `selected` attribute on the matching options and remove it from the others;
   - for a checkbox or radio, set the `checked` attribute where marked and remove it from the unmarked ones.
3. In `unmark` ([feedback-report.js:431](../../feedback/feedback-report.js#L431)), also remove `data-fb-sel` and `data-fb-checked`.
4. Add a line on form state in the screenshot to `feedback/FEEDBACK_REPORT.md`.
5. Run `scripts/sync-ui.ps1` to copy `feedback-report.js` into the apps that have the pattern (Alex, theGolfApp, FamilyTree, BGS, Ierne Snooker), and bump each app's `sw.js` cache.

**Files:** `feedback/feedback-report.js`, `feedback/FEEDBACK_REPORT.md`, and in each app the synced `assets/js/components/feedback-report.js` (never edited there directly) and `sw.js`.

**Verify:**
- In Ierne Snooker, open Manage Comps → Winter 26 D/E (Double-Eliminator, Current ticked), untick one player, and tap the report button. The screenshot thumbnail shows "Double-Eliminator", Current ticked and that player unticked.
- Tick boxes that start ticked still look right, e.g. the report dialog's own "Include screenshot".
- Spot-check one other app after syncing.

**Size:** S, plus the sync and a cache bump in each app.
