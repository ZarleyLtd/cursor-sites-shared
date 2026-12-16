# Account pattern: change password while signed in

Plan for a change to the shared Connect-style account pattern (`account/`). It came up on 15 Dec 2026 while bringing CrossGunsSnooker up to the pattern (`CrossGunsSnooker/docs/plans/accounts-invites-and-feedback.md`, item A9). Alex already has the feature, which makes it the reference.

**Status:** item 1 built (15 Dec 2026), together with a wording change decided the same day: the pattern says **nickname**, never "handle", in everything people read (code and API fields may keep `handle`). Item 2 (Alex) built (16 Dec 2026, branch `change-password-ends-sessions`): `changePassword` ends the account's other sessions in the same transaction, with a per-account rate limit; deployed.

**Build order:** this plan first, so that the spec and the skill describe the feature. Then CrossGunsSnooker item A9 builds it in that app. Alex needs one small change (item 2). The other apps (ierne-snooker, theGolfApp, BGS, Stomper, FamilyTree) get it in their own work, when wanted.

| Item | Kind | Size |
|---|---|---|
| [1. Spec and skill: Change password](#item-1-spec-and-skill-change-password) | pattern | S |
| [2. Alex: end the other sessions](#item-2-alex-end-the-other-sessions) | app | S |

## Why

Today the pattern has only one way to get a new password: ask an admin for a reset code. That is right for a forgotten password, but someone who is signed in and knows their password shouldn't need an admin. Alex has had **Change password** in its account menu since it was built. No other app has it, and the spec doesn't mention it. Product rule 5 lists "switch account / reset / sign out" in the account UI, where "reset" is unclear, because a reset needs an admin's code.

## Item 1: Spec and skill: Change password

**`account/USER_ACCOUNT.md`:**

- **Vocabulary:** add **Change password**: "Set a new password while signed in, by typing the current one. No admin is needed."
- **Product rules:** a new rule 5 after rule 4 (Forgot password); the rules after it move down one:
  > **Change password**: a signed-in user can change their own password from the account UI: current password, new password, and the new password again. A wrong current password gives "Current password is wrong". A change ends the account's other sessions and keeps this one. Forgot password stays the admin reset code: Change password needs the current password, so it is no way round a lost one.
- **Rule 5 (Chrome):** "opens account UI (switch account / reset / sign out)" becomes "opens account UI (**change password**, switch account, sign out)".
- **Server side:** a `changePassword`-style action, per app:
  - It needs a session.
  - It is rate-limited per account and per IP, like connect.
  - It checks the current password with the same hash as connect.
  - It checks the new password with the same rules as register.
  - It revokes the account's other sessions but not the calling one.
  - It never logs either password.
- **Client checklist:** add "[ ] Change password (current + new ×2) in the account UI".
- **Form:** title **Change password**; fields **Current password** (`autocomplete="current-password"`), **New password** and **Type the new password again** (both `new-password`); submit **Change**; on success a [brief message](../ui/BRIEF_MESSAGE.md) "Password changed" and the dialog closes. If the two new passwords differ: "The two passwords don't match. Type the same password in both boxes." (Alex's wording.)
- **Help keys** (for apps with contextual help): `account.changePassword` (the menu entry), `account.currentPassword`, plus the existing `password` / `password2` keys.
- **Reference implementations** table: Alex for Change password (`openChangePassword` and the account menu in `assets/js/utils/account-session.js`; `changePassword` in `supabase/functions/alex-api/accounts.ts`).

**`skills/jp-user-account/SKILL.md`** (and the installed copy, `~/.claude/skills/jp-user-account/SKILL.md`):

- Vocabulary: add **Change password**.
- Product rule 2: the signed-in chip opens the account UI "(change password, switch account, sign out)".
- Checklist: "[ ] Change password: current + new password, from the account UI; it ends other sessions."
- Reference implementations: Alex for Change password.

**`README.md`:** update if it describes the account pattern's features.

**Verify:** read the spec section against Alex's code. After item 2 they should agree, apart from app names.

## Item 2: Alex: end the other sessions

Alex's `changePassword` (`supabase/functions/alex-api/accounts.ts`) checks the current password and saves the new one, but leaves the account's other sessions signed in. Add, in the same transaction as the update:

```sql
update alex.sessions set revoked_at = now()
 where account_id = <actor.accountId> and revoked_at is null and id <> <this session id>
```

The actor needs the calling session's id for this; check what `requireActor` holds. Also add a per-account rate limit next to the per-IP one. Deploy, then test with two browsers: change the password in one, and the other is asked to Connect again on its next load.

Commit in Alex referring to this plan (`(account-change-password item 2)`).

## Decided

- **The other sessions end** when the password changes (John, 15 Dec 2026). It is what a person expects after changing a password because they think someone else knows it, and it matches what a reset already does.
- **Nickname, not handle** (John, 15 Dec 2026). In the spec the vocabulary entry, the rules, the message templates (the `{handle-word}` placeholder is gone; `{handle}` became `{nickname}`), the error text and the checklist all say nickname. Apps that still show "Handle" (CrossGunsSnooker, ierne-snooker) change it in their own account work.
