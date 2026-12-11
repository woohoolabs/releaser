#!/usr/bin/env bash
set -euo pipefail

releaser=$(cd "$(dirname "$0")/.." && pwd)/bin/releaser
sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GH_REPO=example/project
export TEST_REMOTE="$sandbox/remote"
export PATH="$sandbox/bin:$PATH"

git init -q --bare "$sandbox/remote"
git init -q -b main "$sandbox/project"
cd "$sandbox/project"
git config user.name Tester
git config user.email test@example.com
git remote add origin "$sandbox/remote"
mkdir "$sandbox/bin"
cat > "$sandbox/bin/gh" <<'STUB'
#!/usr/bin/env bash
set -eu
version=$3
test "$(git --git-dir="$TEST_REMOTE" log -1 --format=%s refs/heads/main)" = "Bump version"
test "$(git --git-dir="$TEST_REMOTE" rev-parse refs/heads/main^)" = "$(git rev-parse "refs/tags/$version^{}")"
printf '%s\n' "$@" > "$PWD/arguments"
cat > "$PWD/notes"
STUB
chmod +x "$sandbox/bin/gh"

{
    printf '## 1.0.0 - 2000-01-01\n\nOld notes.\n'
    # Exceed a pipe buffer and preserve a historical file without a final newline.
    awk 'BEGIN { for (i = 1; i <= 5000; i++) print "- A historical changelog entry." }'
    printf '\n# 0.9.0-alpha.1 - 1999-01-01\n\nBC BREAKS:\n\n- Historical change.'
} > CHANGELOG.md
git add CHANGELOG.md
git commit -qm Initial
git tag 1.0.0
git push -qu origin main
today=$(date +%Y-%m-%d)

remote_git() {
    git --git-dir="$TEST_REMOTE" "$@"
}

run_release() {
    printf '%s\n%s' "$1" "$2" | "$releaser" release --no-signing
}

# These index and worktree changes must stay out of both commits.
echo staged > unrelated
git add unrelated
echo unstaged > unrelated
git tag -am "Private experiment" local-only

release() {
    local version=$1 choice=$2 previous=$3
    git show "$previous:CHANGELOG.md" > "$sandbox/history"
    {
        printf '## Unreleased\n\n'
        cat <<'ENTRY'
ADDED:

- First entry.

CHANGED:

-

## 1.0.0 migration examples

````markdown
## 0.1.0 - 2000-01-01
BC BREAKS:
FIXED:
```
````

REMOVED:

DEPRECATED:

- Use the replacement API.

FIXED:

- Second entry.
  Its explanation.

ENTRY
        cat "$sandbox/history"
    } > CHANGELOG.md

    run_release "$version" "yy$choice"
    local release_commit
    release_commit=$(git rev-parse "refs/tags/$version^{}")
    test "$(git log -1 --format=%s "$release_commit")" = "Release $version"
    test "$(git log -1 --format=%s)" = "Bump version"
    test "$(git rev-parse HEAD^)" = "$release_commit"
    test "$(git rev-parse HEAD)" = "$(remote_git rev-parse refs/heads/main)"
    test "$release_commit" = "$(remote_git rev-parse "refs/tags/$version^{}")"
    test "$(git diff-tree --no-commit-id --name-only -r "$release_commit")" = CHANGELOG.md
    test "$(git diff-tree --no-commit-id --name-only -r HEAD)" = CHANGELOG.md
    test "$(git show :unrelated)" = staged
    test "$(cat unrelated)" = unstaged
    if remote_git show-ref --verify --quiet refs/tags/local-only; then exit 1; fi

    cat > "$sandbox/expected-notes" <<'NOTES'
ADDED:

- First entry.

## 1.0.0 migration examples

````markdown
## 0.1.0 - 2000-01-01
BC BREAKS:
FIXED:
```
````

DEPRECATED:

- Use the replacement API.

FIXED:

- Second entry.
  Its explanation.
NOTES
    {
        printf '## %s - %s\n\n' "$version" "$today"
        cat "$sandbox/expected-notes"
        printf '\n'
        cat "$sandbox/history"
    } > "$sandbox/expected-release"
    git show "$release_commit:CHANGELOG.md" | diff -u "$sandbox/expected-release" -
    {
        printf '## Unreleased\n\nADDED:\n\nCHANGED:\n\nREMOVED:\n\nDEPRECATED:\n\nFIXED:\n\n'
        cat "$sandbox/expected-release"
    } > "$sandbox/expected-next"
    diff -u "$sandbox/expected-next" CHANGELOG.md
}

reject() {
    local before
    before=$(git rev-parse HEAD)
    cp CHANGELOG.md "$sandbox/before"
    if run_release "$1" yyy > "$sandbox/rejection" 2>&1; then
        echo "Unexpectedly accepted $1" >&2
        exit 1
    fi
    grep -Fq "$2" "$sandbox/rejection"
    test "$(git rev-parse HEAD)" = "$before"
    cmp "$sandbox/before" CHANGELOG.md
}

# A later valid heading cannot hide an invalid first entry.
printf '# Changelog\n\n## Unreleased\n\n- Item\n' > CHANGELOG.md
reject 1.0.1 'first changelog entry'
printf '## Unreleased\n\nADDED:\n\nFIXED:\n-\n' > CHANGELOG.md
reject 1.0.1 'no release notes'
for heading in '# Unreleased' '### Unreleased' '## unreleased'; do
    printf '%s\n- New entry\n' "$heading" > CHANGELOG.md
    reject 1.0.1 'first changelog entry'
done
printf '## Unreleased\n\nBC BREAKS:\n\n- Item\n' > CHANGELOG.md
reject 1.0.1 'Unknown changelog section BC BREAKS:'
printf '## Unreleased\n\nFIXED:\n- Fix\n\nDEPRECATED:\n- Old API\n' > CHANGELOG.md
reject 1.0.1 'Changelog sections must follow this order'

printf '## Unreleased\n- New entry\n' > CHANGELOG.md
for version in 1.0 01.0.0 1.0.0-alpha1 1.0.0-Beta1 1.0.0-BETA1 1.0.0-rc1 1.0.0-Rc1 \
    1.0.0-beta 1.0.0-RC 1.0.0-beta.1 1.0.0-RC-1 1.0.0-beta1a 1.0.0-beta1-RC1 1.0.0+build 1.0.0-RC1+build; do
    reject "$version" 'Invalid version'
done
reject 1.0.0 'already exists'
if run_release 1.0.1 n; then exit 1; fi
test "$(git rev-parse HEAD)" = "$(git rev-parse 1.0.0)"
test "$(head -1 CHANGELOG.md)" = '## Unreleased'

release 1.0.1 n 1.0.0
test ! -f arguments
release 1.1.0 y 1.0.1
printf '%s\n' release create 1.1.0 --repo example/project --verify-tag --title 1.1.0 --notes-file - > expected
diff -u expected arguments
diff -u "$sandbox/expected-notes" notes
unset GH_REPO
cat > "$sandbox/bin/test-ssh" <<'STUB'
#!/usr/bin/env bash
exec git-receive-pack "$TEST_REMOTE"
STUB
chmod +x "$sandbox/bin/test-ssh"
export GIT_SSH_COMMAND="$sandbox/bin/test-ssh" GIT_SSH_VARIANT=ssh
git remote set-url origin ssh://git@github.com/example/project.git
release 1.2.0-beta1 y 1.1.0
grep -qx -- '--prerelease' arguments
release 1.2.0-RC12 y 1.2.0-beta1
grep -qx -- '--prerelease' arguments
grep -qx -- 'github.com/example/project' arguments

# A release can use uncategorized notes. Declining the push keeps its
# tag and both commits local, and leaves the next entry ready to fill.
published_head=$(git rev-parse HEAD)
rm arguments
printf '## Unreleased\n\nFree-form release notes.\n' > CHANGELOG.md
if run_release 2.0.0 yn; then exit 1; fi
test "$(git rev-parse HEAD^)" = "$(git rev-parse '2.0.0^{}')"
test "$(git log -1 --format=%s)" = "Bump version"
test "$(remote_git rev-parse refs/heads/main)" = "$published_head"
if remote_git show-ref --verify --quiet refs/tags/2.0.0; then exit 1; fi
test ! -f arguments
printf '## Unreleased\n\nADDED:\n\nCHANGED:\n\nREMOVED:\n\nDEPRECATED:\n\nFIXED:\n\n## 2.0.0 - %s\n\nFree-form release notes.\n' "$today" > expected
diff -u expected CHANGELOG.md
reject 2.0.1 'no release notes'

# An existing tag on the destination must not advance the remote branch.
remote_git tag 2.0.1 refs/heads/main
printf '## Unreleased\n\nFIXED:\n\n- Item\n' > CHANGELOG.md
if run_release 2.0.1 yyy; then exit 1; fi
test "$(remote_git rev-parse refs/heads/main)" = "$published_head"
test "$(remote_git rev-parse refs/tags/2.0.1)" = "$(remote_git rev-parse refs/heads/main)"
test ! -f arguments
