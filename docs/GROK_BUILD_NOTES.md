# grok-build: what's here and how to try it

This branch is an independent build of `docs/PLAN.md` (tekcor.new v14), personal-use scope only.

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
  "Use a GitHub token instead" also works for trying the app, but tekcor never hands a pasted token to the
  build computer (it can administer repos), so AI building needs the GitHub App sign-in.
- **Keys.** OneProvider key, E2B key for the "keys" project, and (optional) E2B key for the "sandboxes" project.
- **Monthly cap.** No default; you type it.

## AI building (build computer)

The build computer is an E2B sandbox made from the `tekcor-worker` template. Before the app can start one:

1. In the GitHub repo: Settings → Secrets and variables → Actions → New repository secret,
   name `E2B_API_KEY`, value = your E2B key (keys project).
2. Actions → "E2B templates" → Run workflow (branch `grok-build`). It builds `tekcor-worker`,
   `tekcor-preview` and `tekcor-inspector` on E2B (a few minutes).
3. In the app: Settings → Build computer & AI → Set up build computer.

## What works / what doesn't yet

See the final report in the PR/branch description. Short version: steps 1-3 (shell, build computer,
Quick Build) and the manual Roadmap board are built; Guided build, Supabase, Canvas, ZIP import and
Skills (steps 4-9 beyond the board) are not.
