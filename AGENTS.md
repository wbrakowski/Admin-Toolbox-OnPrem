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
