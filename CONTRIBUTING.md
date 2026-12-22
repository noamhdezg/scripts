# Contributing

## Branch Naming

Use descriptive branch names:

- feat/
- fix/
- docs/
- test/
- ci/
- chore/

## Commit Convention

Follow Conventional Commits:

type(scope): description

Examples:

feat(system): add system information script
fix(backup): validate backup destination
docs: update README

## Bash Standards

- Use #!/usr/bin/env bash.
- Quote variables.
- Validate user input.
- Handle errors explicitly.
- Use functions when they improve readability.
- Avoid unnecessary root privileges.
- Run bash -n and ShellCheck.

## Pull Requests

Every pull request must describe:

- What changed.
- Why it changed.
- How it was tested.
- Any security implications.
