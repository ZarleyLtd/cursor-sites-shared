# Feedback reports: edit a report after sending it

Plan for a change to the shared feedback report pattern (`feedback/`). It comes from an Ierne Snooker report, and was moved here from that app's `docs/plans/feedback-2026-12-10.md` (item 2) because it belongs to the pattern, not to one app.

| Item | Report | Kind | Size |
|---|---|---|---|
| [1. Reporters can edit their own new reports](#item-1-reporters-can-edit-their-own-new-reports) | Ierne Snooker `8637c381` | idea | M |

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
   - Reports page: the opened report gets an **Edit** button, shown to the reporter while the report is *new* and to reviewers always. It turns the description into a textarea and the kind into a Bug/Idea switch, with Save and Cancel.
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
- Send a test report, open it on Reports and tap Edit. Change the text and switch Bug to Idea, then Save: the list shows the new text and kind.
- Once a reviewer sets it to Planned, a reporter who isn't a reviewer no longer sees Edit, and a direct `editFeedback` call is refused with 409.
- A reviewer can still edit it.

**Size:** M (shared server and spec), then S per app.
