# Plan gaps (recheck of the 22 Missing and 17 Partial items)

Checked against the code itself (iOS SwiftUI app and the worker), not the AUDIT docs.

- Audited: `origin/grok-build` at `0da8ff9` (most recently updated branch as of 7 Dec 2026, America/New_York).
- `main` is still `72de190` (29 Nov). `origin/build-step-1` is `4e14e5a` (29 Nov). Neither is newer than grok-build.
- Original audit was 30 Nov. This file only rechecks those 39 items.

Of the 22 that were Missing, 18 are now Built and 4 are still Missing. Of the 17 that were Partial, 8 are now Built and 9 are still Partial. 13 items still open (12 to build; lost-phone Settings stays out), 26 now done.

Closed in the 7 Dec batch (SHA pending): Problems list; Quick Build 1–3 item checklist; code editor with checkpoint on save; History sheet; MCP ready-made short list; Settings list to revoke tool allowances.

## Still Missing

- Point & Change: tap or circle something in the preview and say what to change. No script handler in the preview. (Part 3 Step 4; Step 7 prompt)
- Model test when a key is added: chat, tools, pictures, and how much it can read; a model that fails the tool test can plan but not build. "Check this key" / "Check and save" only lists models. (Part 5E item 6)
- Weekly encrypted backup of tekcor-data, projects and the Canvas list to Files or iCloud. (Part 5B)
- Live database sections: `_live` is never created at first Publish, there is no backup before Live, and migrations are not pushed to Live. A `schema(..., live:)` helper exists but is unused. (Part 3 Step 5; Part 5H; VERSION 2)

## Still Partial

- Canvas, what the AI can open: pictures are size only; PDFs are text only (no page pictures); videos give no still frames; links are not fetched; .ipa and .apk give a file list only, with no name, version or permissions. (Part 3 Step 8)
- Canvas sealed inspector: its template is built, but files are still opened on the build computer. (Part 3 Step 8; Part 5J)
- Canvas search: a plain name-and-text match on the phone. The AI has no search tool, only `canvas_list`. (Part 3 Step 8)
- Canvas versions: older ones are kept and can be opened, but there is no "what changed?" comparison. (Part 3 Step 8)
- Searching old messages: the AI has no tool to look up exact details from messages that were summed up. (Part 3 Step 4; Part 5K)
- MCP sign-in: key only. No OAuth or the extra sign-in checks. (Part 3 Step 9; Part 5L)
- Publish: replaces only that app's folder, not the whole site with every app rebuilt, and there is no hash routing. (Part 3 Step 6; VERSION 2)
- Lost-phone steps and the honest-limits note (banner timing, don't swipe tekcor away) are still absent from Settings. They were removed earlier at request (t64u). (Part 5B; Part 4.1)
- Security test suite: no canary secret, egress-probe or push-protection checks in the code. (Part 5B; Part 5F)

## Now Built (were Missing)

- Auto-Run / Ask First switch (RunBars, saved in settings). (Part 1; Part 3 Step 4)
- Notifications: done (preview picture and Open preview), failed (Go back to last working), 80% spending alert, grouped by project. (Part 4.1)
- Lock Screen Approve / Not now, with Face ID (`authenticationRequired`) and the "Approved, building again" / "Couldn't reach…" follow-up. (Part 4.1)
- Background check-ins: the iOS refresh task now reads running jobs and posts done / failed / needs-you. (Part 4.1)
- "Live progress stopped. Your build is still running." with Stop build and Keep going. (Part 4.1)
- "Raise cap and carry on" after "Paused: monthly cap reached". (Part 5C)
- E2B credit-left gauge and the warning below $20 (an estimate; E2B has no balance API). (Part 5C; Part 6)
- Once-a-day check of tekcor's spending record against the OneProvider balance. (Part 5C)
- More than one AI connection (OpenRouter, Anthropic, OpenAI, Google, Custom). (Part 5E)
- Backup connection used when the main one is down. (Part 5E)
- Planning model and picture model choices. (Part 5E)
- Delete all my data. (Part 5B)
- Unpublish. (VERSION 2)
- Canvas: the cheap AI summarises a note or file when it is added (links still skip this). (Part 3 Step 8)
- Canvas: Paste from the clipboard. (Part 3 Step 8)
- Picture cost estimate before a Roadmap is written. (Part 3 Step 2)
- Quick Build 1–3 item checklist with a test on each item, shown before Start building. (Part 3 Step 2)
- Problems list in tekcor-data (`errors/*.jsonl`, GET /problems), shown in the project menu. (Part 5G)

## Now Built (were Partial)

- "Roadmap finished" in chat, with More Ideas. (Part 3 Step 2)
- "Make a skill from this chat" (menu + `/skills/draft`). (Part 3 Step 9)
- Fuel gauge at the top of Home. (Part 3 Step 1)
- Certificate expiry warnings at 30, 7 and 1 days (banner on Home). (Part 4.1)
- Code editor: Save writes one file as a checkpoint (including projects that live on a tekcor-data branch). (Part 3 Step 4; Step 7 prompt)
- History sheet: lists checkpoints from the worker's /history, with "Go back to this point". (Part 3 Step 4)
- MCP ready-made short list on Connect a tool. (Part 3 Step 9)
- Settings list of allowed tools with a Revoke button. (Part 5L)
