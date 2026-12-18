#!/usr/bin/env bash
# Optional local secret scan wrapper. Requires gitleaks.
set -euo pipefail

REPO_ROOT="${1:-.}"
if [ ! -d "$REPO_ROOT" ]; then
  echo "Repository path not found: $REPO_ROOT" >&2
  exit 2
fi

if ! command -v gitleaks >/dev/null 2>&1; then
  echo "gitleaks is not installed. Install it using your approved package manager." >&2
  exit 2
fi

gitleaks detect --source "$REPO_ROOT" --redact --no-banner
