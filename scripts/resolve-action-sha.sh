#!/usr/bin/env bash
# Prints the full commit SHA for the newest release of a GitHub Action major version,
# so workflows can pin to an immutable commit instead of a movable tag.
# Usage: resolve-action-sha.sh owner/repo major   e.g. actions/checkout v6
set -euo pipefail
repo="$1"; major="$2"
refs="$(git ls-remote --tags "https://github.com/${repo}.git")"
tag="$(printf '%s\n' "$refs" | awk '{print $2}' | sed 's#refs/tags/##; s#\^{}##' \
      | grep -E "^${major}\.[0-9]+\.[0-9]+$" | sort -uV | tail -1)"
[[ -n "$tag" ]] || { echo "No ${major}.x.y tag found for ${repo}" >&2; exit 1; }
# Annotated tags have a ^{} line pointing at the actual commit; prefer it.
sha="$(printf '%s\n' "$refs" | awk -v t="refs/tags/${tag}^{}" '$2==t{print $1}')"
[[ -n "$sha" ]] || sha="$(printf '%s\n' "$refs" | awk -v t="refs/tags/${tag}" '$2==t{print $1}')"
echo "${repo}@${sha} # ${tag}"
