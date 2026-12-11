# grok-build: what's here and how to try it

This branch is an independent build of `docs/PLAN.md` (tekcor.new v14), personal-use scope only. The app is called Rocket (bundle id `com.tekcor.app` and the TEKCOR_* build names stay as they are).

## Try it on your iPhone (no Mac needed)

1. Open this link on the iPhone in Safari, signed in to nothing:
   https://nightly.link/2c2bhdhw9z-cell/Tekcor.new/workflows/build-ios.yml/grok-build/tekcor-ipa.zip
2. Tap the zip in Files to unzip it. You get `tekcor-…-unsigned.ipa`.
3. Open the .ipa in your signing app, sign it with your CertDrop certificate, install.
4. Screenshots of every screen (light and dark) are in the `screenshots` artifact of the same workflow:
   https://nightly.link/2c2bhdhw9z-cell/Tekcor.new/workflows/build-ios.yml/grok-build/screenshots.zip

## First run

- **GitHub sign-in.** The plan uses a GitHub App with device flow. You haven't registered one yet, so the
  sign-in screen has a "Set up the GitHub App" sheet with tap-by-tap steps, then you paste its Client ID.
  "Use a GitHub token instead" also works for trying the app, but Rocket never hands a pasted token to the
  build computer (it can administer repos), so AI building needs the GitHub App sign-in.
- **Keys.** OneProvider key, E2B key for the "keys" project, and (optional) E2B key for the "sandboxes" project.
- **Spending.** There is no monthly cap; your OneProvider balance is the limit (Settings shows the fuel left).

## AI building (build computer)

The build computer is an E2B sandbox made from the `tekcor-worker` template. **There is nothing to set up.**
The phone builds the template itself through E2B's API with the saved E2B key the first time you send a
request (and again after each tekcor update): `POST /v3/templates` + `POST /v2/templates/{id}/builds/{build}`
with a recipe that starts from the public `node:24` image and fetches the worker from the exact commit the
app was built from (public repo, pinned). Progress lines show in the chat; E2B's own error text is shown if
it refuses. `tekcor-preview` and `tekcor-inspector` are then built quietly in the background (with the
sandboxes key if you added one). No GitHub workflow or repository secret is involved.
(`worker/scripts/templates.ts` and the "E2B templates" workflow remain only as a developer tool.)

## What works / what doesn't yet

Home with swipeable live app previews, the chat with the model and effort chip in the composer, Plan Mode, the Roadmap board, Canvas, Skills, Connections (GitHub, Supabase and other tools), ZIP import and export, repo cloning, and the weekly backup are built. The app has one look (System, Dark or Light, with a neutral primary colour) and no colour or theme picker. The model is chosen in the chat box, never in Settings. Still to come: iCloud backup, AI-written Helper checks, and Android.


## GitHub App permissions (fix for "GitHub couldn't create the private repository")

GitHub only lets a GitHub App sign-in create repositories (`POST /user/repos`) when the app has
**Repository creation: Read and write** (GitHub's narrower alternative to Administration). Without it,
GitHub answers `403 Resource not accessible by integration`, which is what Rocket showed.

Set the app's **Repository permissions** to:

| Permission | Access |
|---|---|
| Contents | Read and write |
| Repository creation | Read and write |
| Pages | Read-only |
| Actions | Read-only |
| Metadata | Read-only (always on) |
| Administration | **No access** (tekcor never hands an admin-capable sign-in to the build computer) |

No private key and no client secret are needed: tekcor uses device flow only.

If you already made the app:

1. github.com → Settings → Developer settings → GitHub Apps → your app → **Permissions & events** →
   set **Repository creation** to Read and write → **Save changes**.
2. github.com → Settings → Applications → **Installed GitHub Apps** → your app → **Configure** →
   **Review request** → **Accept new permissions**.
3. In tekcor: Settings → Sign out of GitHub, then sign in again (the new sign-in carries the permission).

Fallback if GitHub still refuses: create a private repository named exactly `tekcor-data` at
https://github.com/new?name=tekcor-data&visibility=private (leave it empty), add it under Installed
GitHub Apps → Configure → Only select repositories, then tap **Try again** in tekcor. tekcor fills an empty
tekcor-data by itself. The in-app "GitHub said no" sheet shows GitHub's own status and message and links
to each of these pages.

### Update: no more manual GitHub steps for projects

- `tekcor-data` was created for you (private, `2c2bhdhw9z-cell/tekcor-data`). tekcor fills it on first sign-in.
- The Client ID of tekcor-tterb is built in, so sign-in is one tap.
- If GitHub won't let tekcor create a project repo, the project lives on its own branch of tekcor-data
  (`project/<slug>`, no shared history). That needs only Contents access. Deleting such a project hides it
  and never archives tekcor-data.
- The one thing the GitHub App installation must allow: access to `tekcor-data` (Installed GitHub Apps →
  tekcor-tterb → Configure → tick tekcor-data, or "All repositories"), and accepting any pending permission request.

### Update: Connectors (grok-build-79)

- The Settings row that opens connections is now **Connectors** (puzzle-piece icon) and shows how many are connected.
- That page is titled **Connectors**. Its top caption now starts fully below the header instead of being cut in half.
- **Browse connectors…** opens a Connectors directory: a search bar, category chips (All, Dev, Design, Productivity,
  Payments, Cloud), and rows with a plain icon, name, one-line description and a **Connect** pill (**Connected** once added).
- The directory lists the 8 earlier ready-made tools plus Figma, Vercel, Supabase, Intercom and Webflow. Asana is left out
  because its current server needs a pre-registered client.
- Tapping **Connect** fills in that tool and checks it; you then sign in or add a key and tap **Add** as before.
- **Add custom connector** at the bottom opens the manual name and address form. **Add a web service…** is unchanged.
