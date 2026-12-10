#!/usr/bin/env bash
set -eu

releaser=$(cd "$(dirname "$0")/.." && pwd)/bin/releaser
sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GH_REPO=example/project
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
printf '%s\n' "$@" > "$PWD/arguments"
cat > "$PWD/notes"
STUB
chmod +x "$sandbox/bin/gh"

printf '## 1.0.0 - 2000-01-01\n\nOld notes.\n' > CHANGELOG.md
git add CHANGELOG.md
git commit -qm Initial
git tag 1.0.0
git push -qu origin main
today=$(date +%Y-%m-%d)

release() {
    version=$1 choice=$2
    printf '## %s - %s\n\nFirst paragraph.\n\n## Examples\n\n```markdown\n## 0.1.0 - 2000-01-01\n```\n\n- Second paragraph.\n\n' "$version" "$today" > next.md
    cat CHANGELOG.md >> next.md
    mv next.md CHANGELOG.md
    git commit -qam 'Bump version'
    printf '%s\nyy%s' "$version" "$choice" | "$releaser" release --no-signing
    git --git-dir="$sandbox/remote" rev-parse --verify "refs/tags/$version" >/dev/null
}

release 1.0.1 n
test ! -f arguments
release 1.1.0 y
printf '%s\n' release create 1.1.0 --repo example/project --verify-tag --title 1.1.0 --notes-file - > expected
diff -u expected arguments
printf 'First paragraph.\n\n## Examples\n\n```markdown\n## 0.1.0 - 2000-01-01\n```\n\n- Second paragraph.\n' > expected
diff -u expected notes
unset GH_REPO
cat > "$sandbox/bin/test-ssh" <<'STUB'
#!/usr/bin/env bash
exec git-receive-pack "$TEST_REMOTE"
STUB
chmod +x "$sandbox/bin/test-ssh"
export TEST_REMOTE="$sandbox/remote" GIT_SSH_COMMAND="$sandbox/bin/test-ssh" GIT_SSH_VARIANT=ssh
git remote set-url origin ssh://git@github.com/example/project.git
release 1.2.0-beta.1 y
grep -qx -- '--prerelease' arguments
grep -qx -- 'github.com/example/project' arguments
