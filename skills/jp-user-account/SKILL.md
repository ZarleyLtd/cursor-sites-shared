---
name: jp-user-account
description: Implement or reference the CursorSites Connect-style user account pattern (nickname and password, invite-based registration, admin reset codes, read access for guests). Use when the user asks for user accounts, Connect, sign-in with a nickname or handle, change password, contributor or player accounts, registration invites, password reset codes, invite or reset links and the message that sends them, or account chrome like FamilyTree's or the snooker apps', in any app under C:\CursorSites.
---

# Connect-style user account (CursorSites)

People sign in with a nickname and password using **Connect**, so the same account works on every device. Guests can view without an account, but identity and editing need one. An admin issues a one-time **invite** for registration and a one-time **reset code** for forgotten passwords. This pattern is not OAuth, and it is not Admin Mode.

This document covers product, UX and client-session conventions only. Backend endpoints, the schema and `localStorage` key names stay **per app**. Nothing is synced.

## Reference implementations

Copy their shape and retarget the API and storage keys:

- **FamilyTree:** `assets/js/components/shell.js` (Connect / Register / Reset) and `assets/js/utils/tree-access.js` (the `sessionToken` and the contributor "me").
- **ierne-snooker** and **CrossGunsSnooker:** `assets/js/utils/player-session.js` (the dialogs, `whoAmI` and the nav chip).
- **Alex:** the reference for sending invites and reset codes: `assets/js/components/code-dialog.js` (the code dialog, links and messages) and `assets/js/utils/account-session.js` (`openCodeFromLink`, `openRegister`, `openReset`, `openJoinClub`). Alex is also the reference for **Change password**: `openChangePassword` and the account menu in `account-session.js`, and `changePassword` in `supabase/functions/alex-api/accounts.ts`.

## Vocabulary

- **Connect** opens the sign-in form. Use "Connect" on buttons and chips, not "Log in" or "Sign in". Help text may say "sign in".
- **Nickname** is the public username. Say "nickname" in every label, message and help text, never "handle" or "username"; code and API fields may keep `handle`.
- **Register** uses a one-time invite code, then the user picks a nickname and password and links the account to a domain entity (a player or contributor).
- **Reset password** uses a one-time reset code issued by an admin. **Never reuse the invite code for resets.**
- **Change password** sets a new password while signed in, with the current one. No admin is needed.
- **Sign out** ends the session on this device.

## Product rules

1. Public views work with no token.
2. The header or nav chip shows **Connect** to a guest. When signed in, it shows the nickname and opens the account UI (change password, switch account, sign out).
3. Store the session token and an account summary in `localStorage`. On page load, restore them with `whoAmI` or an equivalent. Clear them when the session expires, is disabled, or the user signs out.
4. Dispatch a named `CustomEvent` when the session changes, so the nav and admin chrome can refresh.
5. API calls that need authentication attach the session token. The server hashes passwords, invite codes and tokens, and never logs them.

## Non-player accounts (player apps only)

Only for apps where accounts normally belong to players: CrossGunsSnooker, ierne-snooker, Alex and ierne-tennis. Other apps have no players; skip this.

An invite there can name no player (picker choice **Non-player**), optionally give the account the Approver or Admin role (never both), and carry a note such as "Finbar" so the admin can see later who it was for. CrossGunsSnooker is the reference; follow the spec section **Non-player accounts** in `USER_ACCOUNT.md`.

## Sending invites and reset codes

When an admin makes an invite or reset code, follow the spec section **Sending invites and reset codes** in `USER_ACCOUNT.md`, with Alex as the reference. In short:

- **Code dialog**, shown once: the code in a large box; **Share invite** / **Share code** sends one whole message through the share sheet (**Copy message** where there is none); **Copy code**; the link with **Copy link**; the expiry and "shown only now: if it is lost, make a new one"; **Done**.
- **Message:** use the spec's invite and reset templates. They name the app and what it is, who it is for and what they are invited to, give numbered steps starting with the link, a fallback with the code, a line for people who already have an account (multi-tenant apps), and the expiry. Keep the button names in the message the same as on the forms.
- **Links** on the tenant's home page: `?invite=<code>` and `?reset=<code>&handle=<nickname>`. On load, take them out of the address with `history.replaceState`, preview the invite (no sign-in), open the form filled in and focus the next empty field. Never link or reset silently when someone else is connected on the phone: say so on the form.
- **Server, per app:** invite and reset codes are separate, one-time, expiring and hashed; the invite preview needs no sign-in and is rate-limited; a reset checks the code belongs to that nickname and ends the account's other sessions.

## Checklist for a new app

- [ ] The guest path works.
- [ ] Connect form: nickname + password.
- [ ] Register form: invite code + nickname + password, plus a domain picker if needed.
- [ ] Reset form: nickname + reset code + new password, then Connect.
- [ ] Change password: current + new password, from the account UI; it ends the other sessions.
- [ ] The token and account summary persist and are restored on load.
- [ ] Sign out clears local state and tells the server when possible.
- [ ] The nav chip shows the guest or signed-in state.
- [ ] Invites and reset codes: code dialog, Share message and links that fill in the forms.
- [ ] Contextual-help keys exist for Connect, Register and Reset, if the app uses `jp-contextual-help`.

## Admin Mode is a separate pattern

Admin Mode is a separate unlock: a shared admin secret, or a gate on the manage pages in one browser. An account marked as admin may also unlock admin tools (ierne-snooker and Crossguns do this). Even so, **never merge Admin Mode and Connect into one dialog**, and never replace invite-based accounts with a single site password.

## Full spec

`cursor-sites-shared/account/USER_ACCOUNT.md`.

## Do not

- Default to email login, OAuth or magic links when the user asked for Connect-style accounts.
- Require an account to view public content unless the product explicitly needs it.
- Copy another app's `localStorage` keys or API action names without retargeting them.
