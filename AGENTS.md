# Elisp Coding Conventions

## Structure
- Use `;;; -*- lexical-binding: t; -*-` at the top of every file.
- Group code by responsibility: Constants, Helpers, Core Logic, Interactive Commands.
- Use `provide` at the end of the file.

## Naming
- Public functions: `package-name-function-name` (e.g., `torrent-search-google`).
- Private functions: `package-name--function-name` (e.g., `torrent--fetch-url`).
- Variables: `package-name-variable-name` or `package-name--variable-name` for private.
- Constants: `defconst` with `package-name--constant-name`.

## Complexity
- Prefer `dolist` over `mapcar` when ignoring return values (side effects only).
- Avoid magic strings/numbers; extract them to constants.
- Keep functions short and focused (SRP).

## Testing
- Use ERT (Emacs Regression Test).
- Place tests in `tests/` directory.
- Use `ert-deftest` for defining tests.
