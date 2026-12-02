#!/usr/bin/env bash
#
# Sets the library version everywhere it is written down:
#
#   - library/build.gradle.kts         version = "X.Y.Z"
#   - androidLibrary/build.gradle.kts  version = "X.Y.Z"
#   - gradle/libs.versions.toml        library = "X.Y.Z" (published artifact the
#                                      Pages demo builds with useLocalLibrary=false)
#   - README.md                        every quoted "X.Y.Z" in the usage snippets
#
# Arguments: <new-version>
#
# Only the current version inside quotes (or after "group:artifact:") is
# replaced, so other version numbers (H3, h3-js, ...) are never touched. Running it again with the version already set
# is a no-op, so `make bumpAndPublish` can be retried after a failed publish.
# Nothing is committed.

set -euo pipefail

new="${1:-}"
if [[ ! "$new" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "usage: $0 <X.Y.Z>" >&2
    exit 1
fi

cd "$(dirname "$0")/.."

read_version() { # <file> <key>
    sed -nE "s/^$2 = \"([^\"]+)\"$/\1/p" "$1" | head -n1
}

current="$(read_version library/build.gradle.kts version)"
android="$(read_version androidLibrary/build.gradle.kts version)"
catalog="$(read_version gradle/libs.versions.toml library)"

if [[ -z "$current" ]]; then
    echo "error: no version = \"...\" line in library/build.gradle.kts" >&2
    exit 1
fi
if [[ "$android" != "$current" || "$catalog" != "$current" ]]; then
    echo "error: versions out of sync: library=$current androidLibrary=$android libs.versions.toml=$catalog" >&2
    exit 1
fi

if [[ "$current" == "$new" ]]; then
    echo "Version is already $new, nothing to change."
    exit 0
fi

files=(
    library/build.gradle.kts
    androidLibrary/build.gradle.kts
    gradle/libs.versions.toml
    README.md
)

# perl -pi behaves the same with GNU and BSD tools, unlike sed -i.
old_re="${current//./\\.}"
for f in "${files[@]}"; do
    perl -pi -e "s/(?<=[\":])$old_re(?=\")/$new/g" "$f"
done

echo "Bumped $current -> $new"
git --no-pager diff --stat -- "${files[@]}"
