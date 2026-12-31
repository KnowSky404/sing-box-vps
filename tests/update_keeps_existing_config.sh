#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TMP_DIR=$(mktemp -d)
trap 'rm -rf "${TMP_DIR}"' EXIT

TESTABLE_INSTALL="${TMP_DIR}/install-testable.sh"

sed \
  -e "s|readonly SB_PROJECT_DIR=\"/root/sing-box-vps\"|readonly SB_PROJECT_DIR=\"${TMP_DIR}/project\"|" \
  -e "s|readonly SINGBOX_BIN_PATH=\"/usr/local/bin/sing-box\"|readonly SINGBOX_BIN_PATH=\"${TMP_DIR}/bin/sing-box\"|" \
  -e "s|readonly SINGBOX_SERVICE_FILE=\"/etc/systemd/system/sing-box.service\"|readonly SINGBOX_SERVICE_FILE=\"${TMP_DIR}/sing-box.service\"|" \
  -e 's|main \"\$@\"|:|' \
  <(bash "${REPO_ROOT}/tests/install_fixture_source_helper.sh" --source) > "${TESTABLE_INSTALL}"
bash "${REPO_ROOT}/tests/install_fixture_source_helper.sh" --isolate "${TESTABLE_INSTALL}"

mkdir -p "${TMP_DIR}/bin" "${TMP_DIR}/project"

cat > "${TMP_DIR}/bin/sing-box" <<'EOF'
#!/usr/bin/env bash

if [[ "${1:-}" == "version" ]]; then
  printf 'sing-box version 1.13.5\n'
  exit 0
fi

exit 0
EOF
chmod +x "${TMP_DIR}/bin/sing-box"

cat > "${TMP_DIR}/bin/hostname" <<'EOF'
#!/usr/bin/env bash

printf 'test-host\n'
EOF
chmod +x "${TMP_DIR}/bin/hostname"

export PATH="${TMP_DIR}/bin:${PATH}"

# shellcheck disable=SC1090
source "${TESTABLE_INSTALL}"

GENERATE_CONFIG_COUNT_FILE="${TMP_DIR}/generate_config.count"
POST_CONFIG_COUNT_FILE="${TMP_DIR}/post_config.count"
SETUP_SERVICE_COUNT_FILE="${TMP_DIR}/setup_service.count"
LOAD_STATE_COUNT_FILE="${TMP_DIR}/load_state.count"
printf '0\n' > "${GENERATE_CONFIG_COUNT_FILE}"
printf '0\n' > "${POST_CONFIG_COUNT_FILE}"
printf '0\n' > "${SETUP_SERVICE_COUNT_FILE}"
printf '0\n' > "${LOAD_STATE_COUNT_FILE}"

show_banner() { :; }
check_root() { :; }
check_script_status() { SCRIPT_VER_STATUS=""; }
check_sb_version() { SB_VER_STATUS=""; }
check_bbr_status() { BBR_STATUS=""; }
get_os_info() { :; }
get_arch() { ARCH="amd64"; }
install_dependencies() { :; }
save_warp_route_settings() { :; }
install_binary() {
  cat > "${SINGBOX_BIN_PATH}" <<EOF
#!/usr/bin/env bash

case "\${1:-}" in
  version)
    printf 'sing-box version ${SB_SUPPORT_MAX_VERSION}\n'
    ;;
  check)
    exit 0
    ;;
esac
EOF
  chmod +x "${SINGBOX_BIN_PATH}"
}
get_latest_version() { :; }
generate_config() {
  local current_count
  current_count=$(cat "${GENERATE_CONFIG_COUNT_FILE}")
  printf '%s\n' "$((current_count + 1))" > "${GENERATE_CONFIG_COUNT_FILE}"
}
check_config_valid() { :; }
setup_service() {
  local current_count
  current_count=$(cat "${SETUP_SERVICE_COUNT_FILE}")
  printf '%s\n' "$((current_count + 1))" > "${SETUP_SERVICE_COUNT_FILE}"
}
open_firewall_port() { :; }
display_info() { :; }
check_port_conflict() { :; }
systemctl() {
  if [[ "${1:-}" == "is-active" ]]; then
    printf 'active\n'
  fi
}
display_status_summary() { :; }
show_post_config_connection_info() {
  local current_count
  current_count=$(cat "${POST_CONFIG_COUNT_FILE}")
  printf '%s\n' "$((current_count + 1))" > "${POST_CONFIG_COUNT_FILE}"
}
load_current_config_state() {
  local current_count
  current_count=$(cat "${LOAD_STATE_COUNT_FILE}")
  printf '%s\n' "$((current_count + 1))" > "${LOAD_STATE_COUNT_FILE}"
}

cat > "${SINGBOX_CONFIG_FILE}" <<'EOF'
{
  "inbounds": [
    {
      "type": "vless",
      "listen_port": 443,
      "users": [
        {
          "uuid": "11111111-1111-1111-1111-111111111111"
        }
      ],
      "tls": {
        "server_name": "apple.com",
        "reality": {
          "private_key": "private-key",
          "short_id": [
            "aaaaaaaaaaaaaaaa",
            "bbbbbbbbbbbbbbbb"
          ]
        }
      }
    }
  ],
  "route": {
    "rules": []
  }
}
EOF
cp "${SINGBOX_CONFIG_FILE}" "${TMP_DIR}/config.before-update.json"

cat > "${SB_KEY_FILE}" <<'EOF'
PRIVATE_KEY=private-key
PUBLIC_KEY=public-key
EOF

output=$(update_singbox_binary_preserving_config <<'EOF'

EOF
)

generate_config_calls=$(cat "${GENERATE_CONFIG_COUNT_FILE}")
post_config_calls=$(cat "${POST_CONFIG_COUNT_FILE}")
setup_service_calls=$(cat "${SETUP_SERVICE_COUNT_FILE}")
load_state_calls=$(cat "${LOAD_STATE_COUNT_FILE}")

if ! cmp -s "${TMP_DIR}/config.before-update.json" "${SINGBOX_CONFIG_FILE}"; then
  printf 'expected binary-only update to preserve config byte-for-byte\n' >&2
  exit 1
fi

if (( generate_config_calls != 0 )); then
  printf 'expected update path to preserve existing config, but generate_config ran %s time(s)\n' "${generate_config_calls}" >&2
  exit 1
fi

if (( post_config_calls != 0 )); then
  printf 'expected update path to avoid auto-showing connection info, but post-config display ran %s time(s)\n' "${post_config_calls}" >&2
  exit 1
fi

if (( setup_service_calls != 0 )); then
  printf 'expected binary-only update to preserve the existing service unit, but setup_service ran %s time(s)\n' "${setup_service_calls}" >&2
  exit 1
fi

if (( load_state_calls != 0 )); then
  printf 'expected binary-only update not to migrate or rewrite protocol state, but load_current_config_state ran %s time(s)\n' "${load_state_calls}" >&2
  exit 1
fi

if grep -Fq '当前协议:' <<<"${output}" || grep -Fq '当前端口:' <<<"${output}"; then
  printf 'expected binary update prompt to omit stale single-protocol summary, got:\n%s\n' "${output}" >&2
  exit 1
fi
