# Account pattern: sending invites and reset codes

Plan for a change to the shared Connect-style account pattern (`account/`). It comes from an Alex idea report (`56185a18`, 12 Dec 2026 23:18, mrjohnpower, Ierne Snooker club, Accounts page), reviewed on 13 Dec 2026. Alex's part of the work is item 1 of `Alex/docs/plans/feedback-2026-12-13.md`; this plan is item 2 of that review, moved here because it belongs to the pattern, not to one app.

**Build order:** Alex's reset link first (Alex plan item 1), so the pattern has a working reference for both invites and resets; then this plan. Bringing the pattern into other apps (theGolfApp, BGS, Stomper and the rest) is separate work, done in each app when wanted.

**Progress:** item 1 built in `c8d04e3` (13 Dec 2026). Alex report `56185a18` closed (done) on 13 Dec 2026, with Alex item 1 built in `22484ea`. Plan closed.

| Item | Report | Kind | Size |
|---|---|---|---|
| [1. Shared pattern: sending invites and reset codes](#item-1-shared-pattern-sending-invites-and-reset-codes) | Alex `56185a18` | idea | M |

## Item 1: Shared pattern: sending invites and reset codes

**What was reported:** the reporter likes the way Alex builds invites: the message sends the person straight to Register with the fields filled in, and explains everything (screenshot: a WhatsApp invite to the player Karl with numbered steps, the fallback code and the expiry). They want it as a shared pattern to apply to other apps, for reset codes too. "This is not a request for a change to this app, but an idea for a generalised pattern based on this app."

**What exists today:** `account/USER_ACCOUNT.md` mentions the invite link only briefly (product rule 3: what opening it does) and says nothing about how the message is built, the code dialog, or reset links. The `user-account` skill says nothing about it. theGolfApp, BGS and Stomper each build their invites their own way. Alex's reference code: `assets/js/components/code-dialog.js` (dialog, links, messages) and `assets/js/utils/account-session.js` (`openInviteFromLink`, `wireInvitePreview`, `openRegister`, `openReset`).

**Change:** decided with the reporter: a spec section plus the skill, with Alex as the reference implementation, and no synced file, because each app's dialogs and globals differ.
- New section **Sending invites and reset codes** in `account/USER_ACCOUNT.md`:
  - **The code dialog:** shown once, right after the code is made; the code in a large box; **Share** (the phone's share sheet, or copying the whole message where there isn't one) and **Copy code**; for a link, the link with **Copy link**; the expiry, and "shown only now: if it is lost, make a new one".
  - **The message:** one self-contained text that names the app and what it is, who it is for and what they are invited to ("join *club* as the player *Karl*"), numbered steps starting with the link, a fallback with the code for when the link doesn't fill it in, a line for people who already have an account, and when the code stops working. A matching reset message. Both as templates with placeholders.
  - **Link shapes:** `?invite=<code>` and `?reset=<code>&handle=<handle>`, on the tenant's home page. What opening each does: take it out of the address (`history.replaceState`), preview the invite (no sign-in needed), open the form filled in, focus the next empty field, and never link or reset silently when someone else is connected on the phone.
  - **Server side stays per app**, with the rules that matter: invite and reset codes are separate, one-time, expiring and hashed; a preview action that needs no sign-in.
- Update the `user-account` skill (`skills/user-account/SKILL.md` and the installed copy under `~/.claude/skills/user-account/`) with a short version and a pointer to the section, and add Alex to its reference implementations for this part.

**Files:** `account/USER_ACCOUNT.md`, `skills/user-account/SKILL.md` (and the installed copy).

**Docs to update:** `README.md` if it lists the patterns.

**Verify:** read the section against Alex's `code-dialog.js` and `account-session.js` once Alex's item 1 is built: the templates should give Alex's messages word for word, apart from the app name.

**Size:** M.

**Closing the report:** Alex report `56185a18` is closed (status `done`) when both this item and Alex's item 1 are built.
