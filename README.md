# Woohoo Labs. Releaser

[![Latest Version on Packagist][ico-version]][link-packagist]
[![Software License][ico-license]](LICENSE)
[![Total Downloads][ico-downloads]][link-downloads]
[![Gitter][ico-gitter]][link-gitter]

**Woohoo Labs. Releaser is a lightweight release tool for Open Source projects.**

## Table of Contents

* [Install](#install)
* [Basic Usage](#basic-usage)
* [Versioning](#versioning)
* [Change Log](#change-log)
* [Contributing](#contributing)
* [Support](#support)
* [Credits](#credits)
* [License](#license)

## Install

The only thing you need is [Composer](https://getcomposer.org) before getting started. Then run the command below to get
the latest version:

```bash
$ composer require woohoolabs/releaser
```

You can also download the source code of the repository.

## Basic Usage

Run Releaser from a Git working tree. By default, Git signs both release commits and the annotated tag.
Configure Git signing on your machine, or pass `--no-signing` to create them unsigned.

Start CHANGELOG.md with `# Unreleased` or `## Unreleased` and add the notes for the release under that heading.
Releaser retains that heading level when it writes the release and the next template.

```markdown
## Unreleased

ADDED:

- Support the new export format.

FIXED:

## 1.0.0 - 2025-01-01
```

Run the following command and enter the version you want to release.

```bash
$ ./vendor/bin/releaser release
```

1. On confirmation, Releaser commits CHANGELOG.md as `Release <version>` and tags that commit. The heading becomes
   `<version> - YYYY-MM-DD` using the current date. Empty categories are removed from this entry.
2. Releaser creates a second commit, `Bump version`, which opens the next `Unreleased` entry. Its template includes
   `ADDED:`, `CHANGED:`, `REMOVED:` and `FIXED:`, plus any custom categories from the entry just released.
3. Confirm the push to publish the branch and tag together. Declining keeps both commits and the tag local.
4. Answer the final prompt with `y` to publish a GitHub Release using the notes from the tagged CHANGELOG.md.
   This step uses the authenticated GitHub CLI and marks prerelease versions as prereleases.
   For a custom remote URL, set `GH_REPO` to the GitHub repository receiving the tag.

## Versioning

This library follows [SemVer v2.0.0](https://semver.org/).

## Change Log

Please see [CHANGELOG](CHANGELOG.md) for more information what has changed recently.

## Contributing

Please see [CONTRIBUTING](CONTRIBUTING.md) for details.

## Support

Please see [SUPPORT](SUPPORT.md) for details.

## Credits

- [Máté Kocsis][link-author]
- [All Contributors][link-contributors]

Inspired by [Semver Tool](https://github.com/fsaintjacques/semver-tool).

## License

The MIT License (MIT). Please see the [License File](LICENSE) for more information.

[ico-version]: https://img.shields.io/packagist/v/woohoolabs/releaser.svg
[ico-license]: https://img.shields.io/badge/license-MIT-brightgreen.svg
[ico-downloads]: https://img.shields.io/packagist/dt/woohoolabs/releaser.svg
[ico-gitter]: https://badges.gitter.im/woohoolabs/releaser.svg

[link-packagist]: https://packagist.org/packages/woohoolabs/releaser
[link-downloads]: https://packagist.org/packages/woohoolabs/releaser
[link-author]: https://github.com/kocsismate
[link-contributors]: ../../contributors
[link-gitter]: https://gitter.im/woohoolabs/releaser?utm_source=badge&utm_medium=badge&utm_campaign=pr-badge
