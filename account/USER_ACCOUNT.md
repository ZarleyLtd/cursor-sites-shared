# Pattern: Connect-style user account

How CursorSites apps let a person **Connect** with a nickname and password so the same account works on any device. Viewing stays available as a guest; editing or claiming identity needs an account.

This is a product/UX and client-session convention. Backend endpoints, schema, and `localStorage` key names stay **per app**. There is no file synced by `scripts/sync-ui.ps1`.

## Reference implementations

| App | Client pieces |
|-----|----------------|
| **FamilyTree** | Connect / Register / Reset in `assets/js/components/shell.js`; session in `assets/js/utils/tree-access.js` (`sessionToken` + contributor “me”) |
| **ierne-snooker** | `assets/js/utils/player-session.js` (Connect / Register / Reset dialogs, `whoAmI`, nav chip) |
| **CrossGunsSnooker** | Same player-session shape as ierne-snooker |
| **Alex** | Reference for [sending invites and reset codes](#sending-invites-and-reset-codes): `assets/js/components/code-dialog.js` (the code dialog, links and messages) and `assets/js/utils/account-session.js` (`openCodeFromLink`, `wireInvitePreview`, `openRegister`, `openReset`, `openJoinClub`)); also for **Change password**: `openChangePassword` and the account menu in `account-session.js`, `changePassword` in `supabase/functions/alex-api/accounts.ts` |

Say **“Connect-style user account”** or **“user account pattern”** to mean: follow this spec.

## When to use

- An app needs per-person identity across devices
- Guests may read (or use limited features) without registering
- Admins issue invites; users choose their own nickname and password

## When not to use

- A single shared **Admin Mode** secret that unlocks manage pages on one browser → that is a different pattern (see below)
- Anonymous device-only prefs with no server account
- OAuth / email magic links unless you deliberately extend this model

## Vocabulary

| UI term | Meaning |
|---------|---------|
| **Connect** | Open the sign-in form (prefer this label over “Log in” / “Sign in” on buttons and chips) |
| **Nickname** | Public username (letters/digits; app-defined length rules). Say **nickname** in every label, message and help text, never "handle" or "username". Code, columns and API fields may keep the name `handle`. |
| **Register** | Create an account with a one-time invite/registration code |
| **Reset password** | Set a new password with a one-time admin-issued reset code |
| **Change password** | Set a new password while signed in, by typing the current one; no admin needed |
| **Sign out** | End the session on this device |

Help copy may say “sign in” for clarity; chrome buttons should say **Connect**.

## Product rules

1. **Guest OK** — Public/read views work without an account.
2. **Credentials** — Nickname + password; same account on any device.
3. **Register** — Admin issues a one-time **invite / registration code**. User picks nickname + password and links to the domain entity (e.g. player, contributor). The invite is single-use and may expire.
   **Invite link** (optional; theGolfApp, Alex): the invite message carries a link with `?invite=<code>`. Opening it takes the code out of the address (`history.replaceState`), checks it (a preview call that needs no sign-in), then:
   - **Guest** → Connect first (most people invited to a second society already have an account); connecting links that account. **Register new user** opens Register with the code filled in. (Alex opens Register first.)
   - **Already connected** → a one-tap confirmation ("Link your account *nick* to *player* in *society*?") with **Not *nick*? Use another account**, which signs out and goes back to Connect. Never link silently: the phone may be shared, or the captain may be testing the link.
   - Then a welcome message that stays until tapped, and on to that society's or club's home page.
   - A used or expired code shows "ask for a new invite", unless the account is already in that society or club (the link opened again), when nothing is shown.
4. **Forgot password** — Admin issues a one-time **reset code**. The original invite is **not** reused.
5. **Change password** — A signed-in user changes their own password from the account UI: current password, new password, and the new password again. A wrong current password gives "Current password is wrong". A change **ends the account's other sessions** and keeps this one. It needs the current password, so it is no way round a lost one: that stays the admin reset code.
6. **Chrome** — Header/nav chip:
   - Guest → **Connect**
   - Signed in → nickname (optional display name); opens account UI (change password, switch account, sign out)
7. **Client session** — Store session token + account summary in `localStorage`. On load, restore with `whoAmI` (or equivalent). Clear local state on expire, disable, or sign out.
8. **Change events** — Dispatch a named `CustomEvent` when session changes so nav and admin chrome can refresh.

## Sending invites and reset codes

How an admin hands a fresh invite or reset code to someone else, so the person can act on it from one message without help. Alex is the reference implementation (see the table above). Nothing is synced: each app's dialogs and globals differ, so copy Alex's shape and retarget it.

### The code dialog

Shown once, right after the server makes the code (Alex: `CodeDialog.show`).

- A title that names the person or what the code is for (Alex: "Reset code for *karl*"), and a one-line intro.
- The **code in a large box**, easy to read aloud.
- **Share** (primary): sends the whole message (below) through the phone's share sheet, `navigator.share({ text })`, with the link inside the text so the message stays in one piece. Label it **Share invite** or **Share code**. Where there is no share sheet (desktop, or not a secure context), the button says **Copy message** and copies the message instead. Closing the share sheet (`AbortError`) does nothing; any other failure falls back to copying.
- **Copy code**.
- When there is a link: "Link (fills in the code):", the link in a read-only field, and **Copy link**.
- The expiry and the warning: "Works once, until *date time*. It is shown only now: if it is lost, make a new one."
- One button to close it: **Done**.
- Copy feedback is a [brief message](../ui/BRIEF_MESSAGE.md) next to the button ("Copied", "Message copied", or "Select it and copy" where the clipboard is unavailable).

Before making a reset code, a [confirm dialog](../ui/CONFIRM_DIALOG.md) says what will happen ("You send them a link that opens Reset password with their nickname and the code filled in… It works for 24 hours.").

### The message

One self-contained text the person can follow with no other help. It says:

1. the app's name and what it is, who the message is for and what they are invited to ("join *club* as the player *Karl*");
2. numbered steps, starting with the link;
3. a fallback with the code, for when the link doesn't fill it in;
4. for invites in multi-tenant apps, a line for people who already have an account;
5. when the code stops working.

**Invite template.** Placeholders: `{App}` the app's name; `{about}` what the app is; `{what}` what they are invited to, e.g. "join Crossguns Pool Club as the player Karl" or "join Crossguns Pool Club as a club admin"; `{register-link}` the text of the Connect form's link to Register; `{link}`, `{code}`, `{expiry}` the date and time the code expires.

```text
You're invited to {what} on {App}, {about}.

1. Open this link: {link}
2. Choose a nickname and a password, then tap Register.

If the invite code isn't filled in for you, tap Connect, then "{register-link}", and enter: {code}

Already have an {App} account? Connect first, then open the link again and tap Join.

The code works once, until {expiry}.
```

Leave out the "Already have…" paragraph in an app with one tenant, where an existing account has nothing to join.

**Reset template.** `{nickname}` is the account's nickname; the rest as above.

```text
Here is how to choose a new password for your {App} account, {nickname}.

1. Open this link: {link}
2. Choose a new password, then tap Reset.

If your nickname and the reset code aren't filled in for you, tap Connect, then "Forgot password?", and enter your nickname ({nickname}), this code and a new password: {code}

The code works once, until {expiry}.
```

With Alex's values (`{App}` = Alex, `{about}` = "the snooker and pool app", `{register-link}` = "Register with an invite code") these give Alex's messages word for word. Keep the button and link names in the message the same as on the forms: if a form's button changes, change the message.

### Link shapes

Both links point at the **tenant's home page** (the club or society page, keeping `?club=` or `?societyId=`), or at `index.html` in an app with one tenant:

- Invite: `?invite=<code>`
- Reset: `?reset=<code>&handle=<nickname>` (the parameter keeps the name `handle`). The nickname isn't secret, and the server checks that the code belongs to that account.

Build them with `URL` and `searchParams.set`, so the code is encoded and the tenant parameter is kept.

What opening a link does (Alex: `openCodeFromLink`, called on page load):

1. **Take the parameters out of the address** with `history.replaceState`, so a reload, a bookmark or a screenshot doesn't carry the code.
2. **Invite:** open Register with the code filled in (in a multi-tenant app, **Join** another club or society instead when someone is already connected), **preview** the invite at once (a call that needs no sign-in) to show what it is for, and focus the next empty field. For the guest flow and the linking rules, see product rule 3.
3. **Reset:** open Reset password with the nickname and code filled in and focus the new password.
4. **Never link or reset silently when someone else is connected on the phone.** Say so on the form: "You are connected as *x* on this device; resetting connects you as *nickname* instead." The phone may be shared, or the admin may be testing the link.
5. After a successful reset, connect with the new password and go on as after Connect.

### Server side (per app)

Endpoints, tables and action names stay per app. The rules that matter:

- Invite and reset codes are **separate**: a reset code can't register, and an invite can't reset (Alex keeps both in one table with a `purpose` column, and every lookup names the purpose).
- Codes are **one-time** (claimed atomically before use), **expiring** (Alex: 24 hours for resets), **hashed** at rest, and never logged. The plain code is returned only once, to the admin who made it.
- A **preview** action for invites that needs no sign-in and is rate-limited; it says what the invite is for (tenant, player, role).
- **Change password** needs a session, is rate-limited per account and per IP, checks the current password with the same hash as Connect and the new one with the same rules as Register, and revokes the account's other sessions but not the calling one. Neither password is ever logged.
- A reset checks that the code was issued for that nickname, and gives the same error ("Nickname or reset code is wrong") whether the nickname or the code is wrong. A successful reset ends the account's other sessions.

## Non-player accounts (apps with players only)

**This section applies only to apps where an account normally belongs to a player:** CrossGunsSnooker, ierne-snooker, Alex and ierne-tennis. Most CursorSites apps have no players, and this does not apply to them.

In those apps an invite usually names the player the account is for. Sometimes the account is for someone who is not a player, such as a committee member who approves results or helps run the league. CrossGunsSnooker is the reference implementation; the other player apps can copy it when they need it.

- **The invite names no player.** In the admin's player picker, the choice is labelled **Non-player**. Registering from that invite makes an account with no player (`player_id` null).
- **The invite can give a role:** none, **Approver** or **Admin**, set on the account when it registers. An account is never both Approver and Admin. CrossGuns stores this as `invites.grant_role`, which is null, `approver` or `admin`.
- **The invite can carry a note,** such as "Finbar", so the admin can see later who it was for. It shows on the invite ("Invite for Finbar (Approver)") and, once used, on the account ("Not a player · for Finbar"). CrossGuns keeps the note in the invite's `label` column.
- **The wording says it is not a player.** The invite preview says "You are registering an account that is not a player in the league, as an approver". The code message says what the person is invited to do, e.g. "join … as an approver", or just "make an account" when there is no role. The account dialog says "Not a player". Anywhere a player's name would show, such as who entered or approved a result, the nickname shows instead.
- **Server:** joins from accounts to players are left joins. Register takes the player only from the invite, never from the client. The account summary gives a non-player account an empty player id, so checks such as "is this my match" never match it: it can only do what its role allows.

## Client checklist (new app)

- [ ] Guest path works with no token
- [ ] Connect dialog/sheet: nickname + password
- [ ] Register: invite code + nickname + password (+ domain picker if needed)
- [ ] Reset: nickname + reset code + new password → then Connect
- [ ] Change password (current + new ×2) in the account UI; it ends the other sessions
- [ ] Persist token + account summary; restore on boot
- [ ] Sign out clears local session and notifies the server when possible
- [ ] Nav chip reflects guest vs signed-in
- [ ] API calls that need auth attach the session token
- [ ] Invites and reset codes: code dialog, Share message, links that fill in the forms (see [Sending invites and reset codes](#sending-invites-and-reset-codes))
- [ ] Contextual help keys for Connect / Register / Reset if the app uses that pattern

## Not this pattern: Admin Mode

**Admin Mode** is a separate unlock (shared admin secret or “manage pages” gate on one browser). An account marked admin may *also* unlock admin tools while signed in (ierne / Crossguns), but:

- Do **not** merge Admin Mode and Connect into one dialog
- Do **not** replace invite-based user accounts with a single site password for end users
- Document Admin Mode in the app when needed; it is a second-wave candidate for its own shared spec

## Do not

- Invent “Log in with email” as the default when the user asked for Connect-style accounts
- Require an account to view public content unless the product explicitly requires it
- Reuse registration invites as password-reset codes
- Copy another app’s `localStorage` keys or API action names blindly — retarget them
