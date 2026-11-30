# Build step 1: the shell

This is the note for you, not for the AI. Plain English, no code.

## What this build gives you

- **tekcor itself, as an iPhone app**, written from scratch in Apple's own SwiftUI. Nothing is copied from your other apps.
- **A download you can sign**: every build makes an unsigned `.ipa` and attaches it to a **GitHub Release**, so the link keeps working (workflow download links run out after 90 days).
- **Pictures of every screen, Light and Dark**, taken on a simulator by an automatic test before the build is handed over.
- **In the app**: sign in with GitHub, your keys, the monthly spending cap, the two hard limits, Home, your project list, the empty workspace with Preview / Chat / Plan / Canvas, Settings with themes, the colour picker, and what your signing certificate allows.
- **No AI yet.** That is build step 3 on purpose: the shell is proved first, so a broken shell never wears the name "AI that doesn't work".

## First, once: make tekcor's GitHub App

About five minutes, in GitHub's own settings on your phone's browser. The app has these same steps behind **How do I get this?** on the sign-in screen.

1. Open GitHub in Safari, signed in. **Settings → Developer settings → GitHub Apps → New GitHub App**.
2. Name it `tekcor`; home page can be anything, such as `https://github.com/your-username`.
3. Turn **Webhook** off (the "Active" switch).
4. **Repository permissions**: Contents **read and write**, Administration **read and write**, Metadata **read**, Pages **read**, Actions **read**. Everything else: **No access**.
5. **Where can this GitHub App be installed**: **Only on this account**.
6. Tick **Enable device flow** in the OAuth options.
7. **Create GitHub App**. The page shows a **Client ID** (`Iv23li…`). Copy it.
8. On the left, **Install App**, install it on your account, choose **Only select repositories** and tick just the repositories tekcor may see.
9. Paste the Client ID into tekcor.

Why Administration: the phone creates each project's own private repository, and archiving a deleted project's repository needs it too. At build step 2 the **build computer** gets a separate, much narrower GitHub App (Contents, Metadata, Pages read, Actions read — never Administration), and tekcor refuses to run if that one could administer repositories.

## Getting the build

1. On GitHub, open **Tekcor.new → Actions → Build iOS**.
2. Open the newest run on the `build-step-1` branch.
3. The run's summary has the **download link**; the same `.ipa` is under **Releases → tekcor build N**.
4. Sign it in your signing app (CertDrop or whatever you use) and install it, like your other apps.

The **screenshots** are on the same run: `sheet-light.jpg` and `sheet-dark.jpg` show every screen in one picture, and the individual PNGs are beside them.

## Testing it, in order

1. **Sign in.** Paste the Client ID, tap **Sign in with GitHub**, copy the code, open GitHub, type it, approve. You come back signed in.
2. **First run creates tekcor-data** in your GitHub account: a private repository called `tekcor-data`, with `settings.json` and `projects.json` in it.
3. **Keys.** Paste your OneProvider key, tap **Check this key** — it should say "Works: N models". Paste the E2B key from a project called **keys**. (Make that E2B project in the E2B dashboard if you haven't; the second "sandboxes" key can wait until build step 2.)
4. **Cap.** Type `50`, tap **Set my cap**. Nothing with a cost runs until this is set, and there is no default.
5. **Hard limits.** Two tap-by-tap lists, then **I've set both limits**. Do set them: they are the only limits that hold even if tekcor gets something wrong.
6. **Home.** Type something like "Make an app for my five-a-side club to keep scores", leave **Guided** chosen, tap the arrow.
   - It makes a private repository `tekcor-p-club-scores` in your GitHub account, saves the project list to `tekcor-data`, and opens the workspace.
   - Your sentence is saved as the first message of that project's conversation.
7. **Project list.** Tap the `⋯` on a project: Pin, Rename, Delete. **Delete shows Undo for 5 seconds**; after that the repository is archived (not deleted) in your GitHub account.
8. **Workspace.** Preview / Chat / Plan / Canvas switch. Chat shows your sentence. Nothing pretends to be built.
9. **Settings.** Themes: Automatic, Light, Dark, Soft Matcha, Warm Paper. **Colour** opens the picker: eight circles and a Custom circle, with a live roadmap-card preview at the top. The colour changes everywhere at once.
10. **Close tekcor and open it again.** You stay signed in, your projects and colours come back.
11. **Delete tekcor from your phone and install it again** (same certificate). Sign in: tekcor-data is still there, so you get the **Welcome back** flow — enter the two keys again, and everything else comes back. Your spending cap is not reset.

## Two things only you can check

- **Signing profile and bundle ID.** The app is built unsigned, so it can't read your certificate until you sign it. After you sign and install, Settings → **Signing certificate** shows your App ID, team, expiry date, and whether your certificate allows push. If your certificate uses an **explicit App ID** rather than a wildcard, tekcor's bundle ID has to match it: the one line to change is `PRODUCT_BUNDLE_IDENTIFIER` in `ios/project.yml`, and the builder changes it for you once you tell them the App ID from Settings.
- **The welcome-back flow** is also the test for re-signing with a different certificate team. Different team, same idea: delete tekcor, install the new build, sign in, enter the keys again.

## What this build does not do yet

- No AI, no build computer, no preview. Those are build steps 2 and 3.
- The Chat tab keeps your messages but answers nothing, and says so.
- The Roadmap board is build step 4.
- "Copy to tekcor" in share sheets is declared but only proved at build step 7.

## If a build fails

Nothing gets built on this device: GitHub's Mac builds it. If **Build iOS** goes red, the run's log is the place the builder reads next; you don't need to read it yourself. Tell the builder at which step it turned red and it will take it from there.
