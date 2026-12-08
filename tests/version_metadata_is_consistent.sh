#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
INSTALL_FILE="${REPO_ROOT}/install.sh"
README_FILE="${REPO_ROOT}/README.md"

if [[ $# -ne 0 && ( $# -ne 2 || $1 != --base ) ]]; then
  printf 'Usage: bash tests/version_metadata_is_consistent.sh [--base <commit>]\n' >&2
  exit 2
fi

install_comment_version=$(sed -n 's/^# Version: \(.\+\)$/\1/p' "${INSTALL_FILE}")
install_constant_version=$(sed -n 's/^readonly SCRIPT_VERSION=\"\([0-9]\+\)\"$/\1/p' "${INSTALL_FILE}")
readme_script_version=$(sed -n 's/^- 脚本版本：`\([0-9]\+\)`$/\1/p' "${README_FILE}")

if [[ -z "${install_comment_version}" ]]; then
  printf 'missing install.sh version comment\n' >&2
  exit 1
fi

if [[ -z "${install_constant_version}" ]]; then
  printf 'missing install.sh SCRIPT_VERSION constant\n' >&2
  exit 1
fi

if [[ -z "${readme_script_version}" ]]; then
  printf 'missing README.md script version metadata\n' >&2
  exit 1
fi

if [[ ! "${install_comment_version}" =~ ^[0-9]{10}$ ]]; then
  printf 'install.sh version comment must use YYYYMMDDXX format: %s\n' "${install_comment_version}" >&2
  exit 1
fi

if [[ "${install_comment_version}" != "${install_constant_version}" ]]; then
  printf 'install.sh version comment and constant differ: %s vs %s\n' \
    "${install_comment_version}" \
    "${install_constant_version}" >&2
  exit 1
fi

if [[ "${readme_script_version}" != "${install_constant_version}" ]]; then
  printf 'README.md and install.sh SCRIPT_VERSION differ: %s vs %s\n' \
    "${readme_script_version}" \
    "${install_constant_version}" >&2
  exit 1
fi

version_day=${install_constant_version:0:8}
if [[ "$(date -u -d "$version_day" +%Y%m%d 2>/dev/null)" != "$version_day" ]]; then
  printf 'Invalid script version date: %s\n' "$version_day" >&2
  exit 1
fi

if [[ $# -eq 2 ]] && ! git -C "$REPO_ROOT" diff --quiet "$2" --; then
  base_version=$(
    git -C "$REPO_ROOT" show "$2:src/install/00-preamble.sh" |
      sed -n 's/^readonly SCRIPT_VERSION="\([0-9]\+\)"$/\1/p'
  )
  if [[ ! "$base_version" =~ ^[0-9]{10}$ ]] ||
     (( 10#${install_constant_version} <= 10#${base_version} )); then
    printf 'Script version %s must advance the base version %s\n' "$install_constant_version" "$base_version" >&2
    exit 1
  fi
fi
