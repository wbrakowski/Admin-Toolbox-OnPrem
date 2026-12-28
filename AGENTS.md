# Admin Toolbox OnPrem

Read [.github/copilot-instructions.md](.github/copilot-instructions.md) before making changes.
Follow its coding conventions, public repository rules, safety checks and testing instructions.
Keep detailed build commands and test conventions there as the single source of truth.

## Before implementation

- Check the target Business Central OnPrem version for existing functionality and verify the use case before proposing a new feature. Document the remaining gap.
- Start from an up-to-date main on a feature or fix branch. Preserve unrelated local changes.
- Before changing AL code, build and run the full suite on the unchanged revision. Record the revision and any existing failures.

## Cross-project reuse

- Before changing shared behavior in Record-Deletion-Tool (Cloud) or Admin-Toolbox-OnPrem (OnPrem), read the sibling project's instructions and compare its implementation, tests and work in progress. Check deletion, table suggestions, relation checks, backup and restore, and anonymization as applicable. If the sibling is unavailable, report the gap.
- Reuse compatible code and regression tests. If the same work is underway, coordinate one implementation and port it once verified. Keep both apps independently installable. Respect target APIs, namespaces, object IDs, permissions, production safeguards and logging. Keep OnPrem-only dependencies out of Cloud.
- Verify each changed app separately. Report what was reused, intentional differences and any pending transfer. Follow the linked post-change checklist. Ask before editing the sibling unless the user already authorized both projects.

## Local test environment

- Read target, application, platform and runtime from app/app.json and check test/app.json for compatibility. Use the dedicated local Docker container specified in the linked instructions.
- Verify the container identity, version and test database before publishing or running tests. Start it if stopped. If absent, create it with BcContainerHelper, matching OnPrem artifacts, a fresh CRONUS demo database, the test toolkit and Library Assert. Wait for readiness and verify dependencies.
- Creation and startup of the dedicated test container are authorized. Do not repurpose another project's container, use production or customer data, or replace an incompatible container without approval.
- Keep credentials, logs, binaries and test results outside version control. Never print secrets.

## Definition of done

- Add or update automated AL tests in test/ for every new or changed function. Cover bug fixes with regression tests. Follow the documented test isolation rules and discuss any new exclusions. Documentation-only changes do not require artificial AL tests.
- Build both projects with all six configured analyzers. Compile tests against the newly built app. Publish the app first and the test app second.
- Run the entire test extension in English after implementation. Capture machine-readable results and compare discovered tests with the test sources. Investigate skipped or missing tests and failures. Fix regressions and repeat the full run. Never remove or weaken tests to obtain a pass.
- Report the container version, build diagnostics, passed, failed and skipped counts and any unverified work. A blocked or empty run does not count as a pass.
- Keep documentation current. Only push, create a pull request or merge when authorized. Share the pull request link. Do not request or wait for a Claude review in this repository.

## Mandatory AL quality gate

Run this gate automatically for every AL development change, including tests and build-affecting manifests, before declaring completion, opening a PR or merging. Recheck the final revision. Documentation-only changes require a scope and link check. Never claim AL checks ran for them.

1. Resolve the actual target branch from the PR or origin's default branch. Record the merge base, HEAD and a reproducible snapshot of staged, unstaged and untracked changes in scope. Compare the merge base with the final tree, including new files. List all affected AL files. For an already merged change use its original base and head. Keep unrelated work out of the review and disclose any effects on tests.
2. Run the builds, analyzers and full tests above in the parent session. Capture all diagnostics and test results for this revision. Launch two separate read-only Codex subagents for [Roger Reviewer](.github/review/roger.md) and [GeneralReview](.github/review/general.md). Give each its instructions, repository, scope and reference. Supply Roger only the scoped diff as code input. Give GeneralReview the build and test evidence. Require both complete reports. Never substitute self-review for a missing reviewer.
3. Consolidate findings by file, line, severity, source and explanation. Separate pre-existing issues. Fix critical findings and compilation errors. Present warnings and information together for disposition. Record fixes and reasons for accepted exceptions.
4. After fixes rebuild and rerun tests. Have both reviewers check the delta from the reviewed snapshot. Repeat until critical findings are closed. If the reference is unavailable or scope expands, run a new full review. Any further code change invalidates the previous result.
5. Report initial and final results, skipped steps, fixes, exceptions and status. RED blocks completion for critical issues, failing or incomplete required checks, missing reviewers or stale evidence. YELLOW requires explicit acceptance of remaining warnings or notes. GREEN requires complete checks and no open findings. Passing this local gate grants no publishing or merge permission.
