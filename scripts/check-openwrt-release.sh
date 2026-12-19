#!/usr/bin/env bash
# Detect newest official stable OpenWrt release from downloads.openwrt.org
# and decide whether a new GitHub Release should be built.
set -euo pipefail

REPO=""
REQUESTED_VER=""
FORCE_REBUILD="false"
GITHUB_OUTPUT_FILE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo) REPO="$2"; shift 2 ;;
    --version) REQUESTED_VER="$2"; shift 2 ;;
    --force) FORCE_REBUILD="true"; shift ;;
    --github-output) GITHUB_OUTPUT_FILE="$2"; shift 2 ;;
    *) echo "Unknown arg: $1" >&2; exit 1 ;;
  esac
done

REQUESTED_VER="${REQUESTED_VER#v}"

if [[ -n "$REQUESTED_VER" ]]; then
  if [[ ! "$REQUESTED_VER" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "ERROR: invalid version '$REQUESTED_VER' (expected X.Y.Z)" >&2
    exit 1
  fi
  TARGET_VER="$REQUESTED_VER"
else
  TARGET_VER="$(
    curl -fsSL "https://downloads.openwrt.org/releases/" \
      | grep -oE 'href="[0-9]+\.[0-9]+\.[0-9]+/"' \
      | sed -E 's/href="([^"]+)\/"/\1/' \
      | sort -uV \
      | tail -n 1
  )"
fi

if [[ -z "$TARGET_VER" ]]; then
  echo "ERROR: failed to detect latest stable OpenWrt release." >&2
  exit 1
fi

TARGET_TAG="v${TARGET_VER}"
RELEASE_EXISTS="false"
if [[ -n "$REPO" ]] && command -v gh >/dev/null 2>&1; then
  if gh release view "$TARGET_TAG" --repo "$REPO" >/dev/null 2>&1; then
    RELEASE_EXISTS="true"
  fi
fi

SHOULD_BUILD="true"
if [[ "$RELEASE_EXISTS" == "true" && "$FORCE_REBUILD" != "true" ]]; then
  SHOULD_BUILD="false"
fi

echo "Detected stable OpenWrt: ${TARGET_VER} (tag=${TARGET_TAG}, exists=${RELEASE_EXISTS}, build=${SHOULD_BUILD})"

if [[ -n "$GITHUB_OUTPUT_FILE" ]]; then
  {
    echo "target_version=${TARGET_VER}"
    echo "target_tag=${TARGET_TAG}"
    echo "release_exists=${RELEASE_EXISTS}"
    echo "should_build=${SHOULD_BUILD}"
  } >> "$GITHUB_OUTPUT_FILE"
fi
