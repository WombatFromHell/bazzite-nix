#!/usr/bin/env bash
# just-helpers.sh — the one Justfile entrypoint: source the umbrella that sits beside
# this file, then run the named helper function with the recipe's arguments.
# That is what keeps every recipe body a single call (DESIGN.md §3: entrypoint files
# are small on purpose) — `just` 1.57 runs each recipe line in its own process, so a
# recipe needs a shell of its own only to share state, and the dispatcher is that shell.
#
# Usage: scripts/just-helpers.sh <function> [args...]
# Not for sourcing — source scripts/just-helpers.bash (the umbrella) for that.
set -euo pipefail
_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${_dir}/just-helpers.bash"
# The GitHub API reads are plain curl and authenticate only via GH_TOKEN (check-variants-registry.bash,
# changelog.py); a local run has no env token, so borrow the ambient gh session. Anonymous
# requests share this machine's 60/hour limit and the upstream tag probe fails the whole check.
if [[ -z "${GH_TOKEN:-}" ]]; then
  GH_TOKEN="$(gh auth token 2>/dev/null || true)"
  export GH_TOKEN
  [[ -n "$GH_TOKEN" ]] || warn "no GitHub token: GH_TOKEN is unset and gh is not usable; upstream API probes stay anonymous (60/hour)"
fi
"$@"
