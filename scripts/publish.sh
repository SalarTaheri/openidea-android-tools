#!/bin/sh
# Signs and publishes the plugin to this repository's marketplace branch.
#
# Usage: scripts/publish.sh
#
# Needs in PATH: openidea-plugin, git, curl, python3.
# The publisher key is read from $OPENIDEA_PUBLISHER_KEY, or
# ~/.config/openidea-android-tools/publisher.key.
#
# The branch holds index.json (what OpenIDEA reads as the marketplace) and
# packages/*.oiplugin (what it downloads). Point Settings › Plugins › Plugin
# Repository at:
#   https://raw.githubusercontent.com/<owner>/<repo>/plugins/index.json
set -eu

PUBLISHER=fage
BRANCH=plugins
OFFICIAL_INDEX=https://github.com/l0ng-ai/openidea/releases/latest/download/plugins-index.json

cd "$(dirname "$0")/.."
root=$(pwd)

# Only the top-level keys, before the first [section].
top_level=$(sed -n '1,/^\[/p' plugin.toml)
version=$(printf '%s\n' "$top_level" | sed -n 's/^version = "\([^"]*\)"$/\1/p' | head -n 1)
test -n "$version" || { echo "no version in plugin.toml" >&2; exit 1; }
id=$(printf '%s\n' "$top_level" | sed -n 's/^id = "\([^"]*\)"$/\1/p' | head -n 1)
test -n "$id" || { echo "no id in plugin.toml" >&2; exit 1; }

key=${OPENIDEA_PUBLISHER_KEY:-$HOME/.config/openidea-android-tools/publisher.key}
test -f "$key" || { echo "publisher key not found: $key" >&2; exit 1; }

remote=$(git remote get-url origin)
owner_repo=$(printf '%s' "$remote" | sed -e 's#^git@github.com:##' -e 's#^https://github.com/##' -e 's#\.git$##')
base_url="https://raw.githubusercontent.com/$owner_repo/$BRANCH/packages"

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
package="$id-$version.oiplugin"

echo "==> build"
openidea-plugin build

echo "==> pack $package"
mkdir -p "$stage/packages"
openidea-plugin pack . --key "$key" --publisher "$PUBLISHER" --out "$stage/packages/$package"

echo "==> index"
# Start from the official marketplace so its plugins stay listed, then replace
# this publisher's entry with the package just built.
if curl -fsSL --retry 3 --max-time 60 -o "$stage/index.json" "$OFFICIAL_INDEX"; then
  echo "    base: official marketplace"
elif curl -fsSL --retry 3 --max-time 60 -o "$stage/index.json" \
  "https://raw.githubusercontent.com/$owner_repo/$BRANCH/index.json"; then
  echo "    base: published index"
else
  echo "    base: empty (nothing reachable)"
  printf '{"format":1,"publishers":[],"plugins":[],"revoked":[]}' > "$stage/index.json"
fi
openidea-plugin index "$stage/packages" \
  --publisher "$PUBLISHER" --name "Salar Taheri" --key "$key" \
  --download-base "$base_url" --out "$stage/index.json"

echo "==> publish to $BRANCH"
worktree="$stage/branch"
git fetch --quiet origin "$BRANCH" 2>/dev/null || true
if git rev-parse --verify --quiet "refs/remotes/origin/$BRANCH" >/dev/null; then
  # A detached worktree: the commit is pushed by ref, so the branch name being
  # checked out somewhere else (another worktree, another clone) doesn't matter.
  git worktree add --quiet --detach "$worktree" "refs/remotes/origin/$BRANCH"
else
  git worktree add --quiet --detach "$worktree" HEAD
  git -C "$worktree" rm -rq --cached . 2>/dev/null || true
  git -C "$worktree" clean -qfd
fi

mkdir -p "$worktree/packages"
cp "$stage/index.json" "$worktree/index.json"
cp "$stage/packages/$package" "$worktree/packages/$package"
git -C "$worktree" add index.json "packages/$package"
if git -C "$worktree" diff --cached --quiet; then
  echo "    already published, nothing to push"
else
  git -C "$worktree" -c user.name="$(git -C "$root" config user.name || echo plugin publisher)" \
    -c user.email="$(git -C "$root" config user.email || echo publisher@localhost)" \
    commit --quiet -m "Publish $id $version"
  git -C "$worktree" push --quiet origin "HEAD:refs/heads/$BRANCH"
  echo "    pushed $id $version"
fi
git worktree remove --force "$worktree"

echo
echo "Marketplace: https://raw.githubusercontent.com/$owner_repo/$BRANCH/index.json"
echo "Package:     https://raw.githubusercontent.com/$owner_repo/$BRANCH/packages/$package"
