---
name: jp-feedback-report
description: Add the CursorSites in-app feedback report pattern to an app, or change it — a floating button that sends a bug or idea with the page, open dialogs, page text, field values and a screenshot to the app's own database, a Reports page with statuses and replies, and the review cycle. Use when the user asks to add feedback reports, a report button, bug reports from the app, "report a bug or idea", in-app feedback, or the feedback pattern to an app under C:\CursorSites, or to change the shared report button or dialog.
---

# Feedback report (CursorSites)

Spec: `cursor-sites-shared/feedback/FEEDBACK_REPORT.md` (read it first). Reference app: **Alex**. The review side (plans, building, closing) is the `jp-feedback-review` skill.

## Adding it to an app

Do these in order, and check each with the user where it involves a choice (who may report; whether there is a tenant such as a club or society).

1. **Decide who may report.** Start with the app's main admin only.
2. **Table and bucket.** Copy `cursor-sites-shared/feedback/server/feedback-reports.sql`, fill in `<schema>` and `<app>`, adapt the tenant, account and role lines, and apply it the `jp-shared-supabase` way (`supabase migration new <app>_feedback_reports`, MCP `apply_migration`, rename the local file to the recorded version). Never `db push`.
3. **Server actions.** Port `cursor-sites-shared/feedback/server/feedback.ts` into the app's Edge Function, using the app's own actor, database and storage helpers. Keep the action names, fields and limits of the spec's contract. `mayReport()` matches step 1. Add the actions to the router and the app's API doc. Deploy, and test with a real report.
4. **Client files.** Add the app to `$feedbackTargets` in `cursor-sites-shared/scripts/sync-ui.ps1` and run it: `feedback-report.js` → `assets/js/components/`, `feedback-report.css` → `assets/css/`, `modern-screenshot.js` → `assets/js/vendor/`. Never edit those copies in the app.
5. **The app's config.** Write `assets/js/config/feedback-config.js` (`FeedbackReportConfig`: `canReport`, `submit`, and as needed `reportsUrl`, `cachePrefix`, `accountEvent`, `ready`, `ui`). Copy Alex's as a start. Map `ui` onto the app's own dialog, field and button classes so the dialog looks native; without `ui` it uses the plain default look.
6. **Load it on every page:** the CSS in the head; `feedback-config.js` after the app's config and before `feedback-report.js`; `feedback-report.js` with the other components. Use the app's component or sync mechanism if it has one.
7. **Theme it** in the app's stylesheet: `--feedback-fab-bg`, `--feedback-fab-color`, `--feedback-fab-border` on `.feedback-fab`; `--feedback-accent` on `.feedback-dialog`. Line the button up with the footer's back-to-top button (adjust `bottom` in the app's stylesheet if its footer isn't 54 px).
8. **Reports page.** Build `feedback.html` and its page script with the app's own patterns, following the spec's *Reports page* (Alex: `feedback.html`, `assets/js/pages/feedback.js`). Add it to the menu for whoever may report or review.
9. **Help.** If the app has contextual help, add the spec's help keys (including `feedback.mark` for drawing on pictures, and `feedback.edit` and `feedback.markSent` on the Reports page) and a page entry.
10. **Installable app.** Add the new files to the `sw.js` shell list and bump the cache name.
11. **Docs.** In the app's `CLAUDE.md`, add a **Feedback reports** section with what the `jp-feedback-review` skill needs (table, project ref, bucket, tenant join, page-to-file map, who may report). Update `PROJECT_MAP.md`. Add `.feedback/` to `.gitignore`.
12. **Test.** On a phone: the button shows only for reporters, a screenshot matches the screen (including a sideways-scrolled area and the sticky header), a report sends, appears on the Reports page, and its pictures open.

## Changing the shared code

Edit `cursor-sites-shared/feedback/` (never an app's copy), run `scripts/sync-ui.ps1`, test in Alex and every other target app, then commit in each app (and bump each app's `sw.js` cache). App-specific behaviour belongs in the app's `feedback-config.js`, never in the shared file.

## Do not

- Capture password fields, or anything marked `data-feedback-skip`.
- Make the button visible to people the server won't accept reports from.
- Store reports in another app's schema, or share one table between apps.
