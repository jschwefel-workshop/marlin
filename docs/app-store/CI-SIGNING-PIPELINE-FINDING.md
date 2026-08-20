# Finding: the signed-artifact pipeline has no owning doctrine yet

**Date:** 2026-08-19 · **Project:** Marlin · **Status:** surfaced to owner; doctrine to be authored.

Marlin is the **first project to take the signed direct-download artifact all the way
through `local → stage(forge) → published(GitHub)`**. In doing so it exercised a flow that
the existing doctrines cover only in *pieces* — no single doctrine owns the assembled
orchestration. This file records the finding accurately so the doctrine can be authored;
it does **not** itself originate a portable rule (that is the owner's to author into
CommonMind).

## The flow Marlin established (owner decision, 2026-08-19)

Validated by a full four-lens Prime Directive analysis; all applicable lenses converged.

1. **CI gate (secret-free):** the forge macOS runner runs `swift build` / `swift test`
   on the tagged commit. No signing material is present on the runner. Must be green.
2. **Sign on a SEPARATE principal:** `scripts/release-signed.sh` runs on the trusted host
   (the developer Mac, where the Developer ID cert + notary profile live), building +
   signing + notarising the `.zip` from the same tagged commit.
3. **Promote the artifact:** the signed `.zip` is attached as a release asset that travels
   the pipeline to the GitHub Release (via the forge's `publish.yml`), so the downloadable
   artifact reaches `published` as prescribed — it does not teleport host→GitHub.

## Why this needed a decision, and what the lenses said

- **North Stars** (`project-lifecycle` §4): the stage-as-gate value is served — CI gates
  green *before* the artifact is produced and promoted through the stage.
- **Blueprints:** **no blueprint governs release-artifact-signing shape yet** — a stated
  finding. A `CommonFraming` blueprint for "signed-release pipeline" may be worth authoring.
- **Best Practices** (researched 2026-08-19, sources below): the industry consensus is
  explicit and matched the owner's instinct — **"build, then sign, then verify"** as
  pipeline stages, and **signing keys must NOT live on the same runner that compiles code**
  ("signing should happen on a dedicated, hardened signing server — not on the same build
  agent"). Putting Xcode + certs into the CI VM is the named anti-pattern.
- **Correctness:** the artifact reaching `published` must be the same code CI proved green
  — satisfied because both build from the same pinned tag.

## The doctrine gap (what to author)

The existing doctrines each own a *piece* but none owns the **assembled orchestration**:

| Covered today | By |
|---|---|
| How a build becomes trusted (sign / notarise / staple), signing-identity handling | `publishing-doctrine` §4 |
| Signing material as never-unveilable | `secrets-credentials-doctrine` §0.1 |
| The **source** pipeline `local → stage → published` | `project-lifecycle-doctrine` §4 |
| A release is "a set of artifacts"; SemVer / tags / releases | `versioning-release-doctrine` |

**Not covered by any doctrine:**
- The rule that **signing runs on a principal SEPARATE from the CI build runner**
  (build-then-sign-then-verify; keys never on the compile agent). `publishing-doctrine` §4
  says *how* to sign but is silent on *where signing runs relative to CI*.
- How a **binary release ASSET** (not source) travels `local → stage → published` and is
  attached to the published Release — `project-lifecycle` §4 describes the *source* flow.

**Recommended home:** an addition to `publishing-doctrine` (a new section on the
CI/signing/promotion pipeline) or a new `release-pipeline-doctrine`, cross-linking
`project-lifecycle` §4 and `versioning-release`. **Owner's call to author** — this file only
surfaces the gap; per the agent's directives it does not originate the portable rule.

## Sources (Best Practices lens, read 2026-08-19)

- secure-pipelines.com — Separation of Duties and Least Privilege in CI/CD Pipelines
- signpath.io — Building Trusted Software for macOS (digital signing how-to)
- melatonin.dev — How to code sign and notarize macOS artifacts in CI
- encryptionconsulting.com — Code Signing Best Practices in the SDLC
