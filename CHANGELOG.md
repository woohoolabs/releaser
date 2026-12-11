## Unreleased

ADDED:

- Create and tag a `Release <version>` commit, omitting empty changelog categories. Open the next changelog entry in a separate `Bump version` commit and push both commits with the tag.
- Optionally publish a GitHub Release from the tagged changelog after pushing the tag.
- Check Composer metadata and the command-line interface on PHP 8.5 and 8.6.

CHANGED:

- Start CHANGELOG.md with `# Unreleased` or `## Unreleased` before running Releaser. (__**BREAKING CHANGE**__)

REMOVED:

FIXED:

## 1.2.0 - 2019-04-09

ADDED:

- The `--no-signing` option to disable signing of tags

## 1.1.0 - 2019-01-11

ADDED:

- Support for validating the release date in the change log

CHANGED:

- Commit message is automatically added to the tag

## 1.0.0 - 2019-01-11

- Initial version
