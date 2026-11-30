# spec-ade-release

Public CI for Spec ADE. The source lives in a private repository; the
workflow checks it out with a read-only deploy key and builds the GPUI app:

- the web build (served by the Spec ADE API at `/gpui/`)
- the desktop app, with the server inside: a signed MSIX and a portable exe
  on Windows, `Spec ADE.app` in a disk image on macOS, one binary on Linux
- the server alone (`spec-ade`, one binary) with the Vue UI at `/` and the
  GPUI web build at `/gpui/`, for machines without a screen

Run it from **Actions → Build → Run workflow**. Give a `tag` to publish the
builds as a GitHub release; without one they are kept as workflow artifacts
for 14 days.

Setup: the deploy key's private half is the `SPEC_ADE_DEPLOY_KEY` secret of
this repository; its public half is a read-only deploy key on the source
repository.

The MSIX is signed with a self-signed certificate: its key is the
`MSIX_CERT_PFX` secret (base64 PFX) with password `MSIX_CERT_PASSWORD`, and
its public half is [`spec-ade.cer`](spec-ade.cer) (subject `CN=Spec ADE`,
valid to 2036). Keep the same certificate so new versions install over old
ones. `scripts/pack-msix.ps1` builds the package.
