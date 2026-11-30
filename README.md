# spec-ade-release

Public CI for Spec ADE. The source lives in a private repository; the
workflow checks it out with a read-only deploy key and builds the GPUI app:

- the web build (served by the Spec ADE API at `/gpui/`)
- the desktop app for Windows, macOS and Linux
- the server (`spec-ade`, one binary) with the Vue UI at `/` and the GPUI
  web build at `/gpui/`; the desktop app connects to it

Run it from **Actions → Build → Run workflow**. Give a `tag` to publish the
builds as a GitHub release; without one they are kept as workflow artifacts
for 14 days.

Setup: the deploy key's private half is the `SPEC_ADE_DEPLOY_KEY` secret of
this repository; its public half is a read-only deploy key on the source
repository.
