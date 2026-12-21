# AGENTS.md: rules for automated agents (and a short guide for humans)

GridMind is a Flutter hub of 22 grid puzzle games. Humans: see [CONTRIBUTING.md](CONTRIBUTING.md). This file is the
short list every bot or coding agent must follow. When the two disagree, the stricter one wins.

## 1. Git and review (non-negotiable)
- Work in a **git worktree off `origin/main`**, never in the main checkout:
  `git worktree add ../gridmind-<task> -b auto/<task> origin/main`. Remove it when done.
- Deliver a feature branch and a **ready-for-review PR** (`gh pr create --base main`, no `--draft`). Use a draft only if
  the work is unfinished. Merge `origin/main` into the branch first and state in the PR body that it is mergeable
  and what CI shows.
- **Never** push to `main`, force-push, merge a PR, tag a release, or bump the version in `pubspec.yaml`. Only the
  maintainer does those.
- "Done" needs proof in the PR body: the exact commands and their results.
- One topic per PR. Do not reformat files or lines you did not change.

## 2. Commands (`./scripts/dev`)
- `./scripts/dev lint`: `flutter analyze` (must exit 0).
- `./scripts/dev test`: `flutter test` (0 failures; run it twice if the change touches timing or async code).
- `./scripts/dev sync`: **run before every push and again before opening the PR.** It merges `origin/main`, then
  runs lint and tests. It does not resolve conflicts for you; fix them by hand and rerun.

## 3. Protected and secret files
- Do not edit `.github/`, release signing, or `android/` manifests and Gradle signing config without the maintainer.
  They are covered by `CODEOWNERS`. Never weaken a CI check or a branch rule.
- Never print, log or commit secrets: `dart_defines.json`, `android/key.properties`, `*.jks`, `*.keystore`,
  `local.properties`. The app and all tests must build with the feedback and telemetry keys empty.
- No new dependency without a reason in the PR body.
- Do not generate or edit art, icons or Play Store images unless the task says so.

## 4. Merge-conflict hygiene (many bots run in parallel)
- New UI goes in **new files**. Shared files (`lib/screens/base_game_screen.dart`, `lib/services/game_registry.dart`,
  `lib/screens/settings_screen.dart`) get small single-purpose hooks only; do not move or reorder code you do not own.
- Add tests in **new test files**; do not append to a shared test file.
- Append one row to a changelog or table; never rewrite existing rows.

## 5. Game rules of this repo
- Every game is registered in `GameRegistry` and built on `BaseGameScreen`; keep that contract (game over,
  restart, high-score, career hooks, rules sheet).
- Generators and AI are deterministic from a seed: a change to one needs a seeded test, and an old saved score or
  setting must still load (prune ids that no longer exist; do not crash).
- Every rule a player can switch on is shown in words on the Rules sheet (`lib/utils/rules_text.dart`); a setup
  option must be read by its game, with a test.
- Accessibility is part of done: layout without overflow at 360x640, 412x915, 1080x1920 and 1920x1080 and at text
  scale 1.5, tap targets of at least 48dp, labels on tappable controls. `test/layout_tap_target_audit_test.dart`
  lists the known exceptions; do not add one without a reason in the PR.
- 100% offline core: no ads, no accounts, no tracking. Telemetry and feedback are opt-in (consent prompt and a
  Settings toggle); keep them that way.

## 6. Pinned tools
CI pins the Flutter version in every workflow (`ci_cd.yml`, `golden.yml`); a test checks they match. Bump them
together, after the suite passes on the new version.
