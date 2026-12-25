#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TMP_DIR=$(mktemp -d)
trap 'rm -rf "${TMP_DIR}"' EXIT
REAL_JQ=$(command -v jq)
VERIFY_PROTOCOL_REGISTRY_JSON=$(source "${REPO_ROOT}/install.sh"; protocol_registry_json)
export VERIFY_PROTOCOL_REGISTRY_JSON
VALID_REALITY_PRIVATE_KEY="IEwVBb_qLcYr1L_CTI5exTWbT7qRgZnr43xP8nC0dkM"
VALID_REALITY_PUBLIC_KEY="u9nRBiDRTmyxLQLkiVq-kYFPhRyeZkSo8p9c7s8Dfjo"

PORT_FILE="${TMP_DIR}/port"
UUID_FILE="${TMP_DIR}/uuid"
SNI_FILE="${TMP_DIR}/sni"
REMOTE_ROOT_DIR="${TMP_DIR}/remote-root"
CONFIG_FILE="${REMOTE_ROOT_DIR}/root/.sing-box-vps/runtime/config.json"
LEGACY_KEY_FILE="${REMOTE_ROOT_DIR}/root/.sing-box-vps/runtime/reality.key"
LEGACY_SERVICE_FILE="${TMP_DIR}/legacy-sing-box.service"
PROTOCOLS_DIR="${REMOTE_ROOT_DIR}/root/.sing-box-vps/runtime/protocols"
CONFIG_PRESENT_FILE="${TMP_DIR}/config-present"
SERVICE_FILE_PRESENT_FILE="${TMP_DIR}/service-file-present"
SBV_PRESENT_FILE="${TMP_DIR}/sbv-present"
SERVICE_ACTIVE_FILE="${TMP_DIR}/service-active"
STATE_FILE="${PROTOCOLS_DIR}/vless-reality.env"
INSTANCE_STATE_FILE="${PROTOCOLS_DIR}/vless-reality.d/main.env"
ANYTLS_STATE_FILE="${PROTOCOLS_DIR}/anytls.env"
SOCKS_STATE_FILE="${PROTOCOLS_DIR}/socks.env"
SOCKS_STORE_FILE="${PROTOCOLS_DIR}/instances/socks.json"
HTTP_STATE_FILE="${PROTOCOLS_DIR}/http.env"
HTTP_STORE_FILE="${PROTOCOLS_DIR}/instances/http.json"
SHADOWSOCKS_STATE_FILE="${PROTOCOLS_DIR}/shadowsocks.env"
SHADOWSOCKS_STORE_FILE="${PROTOCOLS_DIR}/instances/shadowsocks.json"
TROJAN_STATE_FILE="${PROTOCOLS_DIR}/trojan.env"
TROJAN_STORE_FILE="${PROTOCOLS_DIR}/instances/trojan.json"
INDEX_FILE="${PROTOCOLS_DIR}/index.env"
ASSERT_LOG_FILE="${TMP_DIR}/assert.log"
CALLS_FILE="${TMP_DIR}/calls.log"
REMOTE_DISPATCH_LOG_FILE="${TMP_DIR}/remote-dispatch.log"
PAYLOAD_FILE="${TMP_DIR}/remote-payload.sh"
STDOUT_FILE="${TMP_DIR}/stdout.log"
STDERR_FILE="${TMP_DIR}/stderr.log"
ARTIFACT_DIR="${TMP_DIR}/artifacts"
INSTALL_COUNT_FILE="${TMP_DIR}/install-count"
EMBEDDED_INSTALL_SCRIPT="${TMP_DIR}/embedded/install.sh"
EMBEDDED_UNINSTALL_SCRIPT="${TMP_DIR}/embedded/uninstall.sh"

printf '9443\n' > "${PORT_FILE}"
printf '11111111-1111-4111-8111-111111111111\n' > "${UUID_FILE}"
printf 'stale.example.com\n' > "${SNI_FILE}"
printf '1\n' > "${CONFIG_PRESENT_FILE}"
printf '1\n' > "${SERVICE_FILE_PRESENT_FILE}"
printf '1\n' > "${SBV_PRESENT_FILE}"
printf '1\n' > "${SERVICE_ACTIVE_FILE}"
: > "${ASSERT_LOG_FILE}"
: > "${CALLS_FILE}"
: > "${REMOTE_DISPATCH_LOG_FILE}"
printf '0\n' > "${INSTALL_COUNT_FILE}"
mkdir -p "$(dirname "${EMBEDDED_INSTALL_SCRIPT}")"
bash "${REPO_ROOT}/tests/install_fixture_source_helper.sh" --source > "${EMBEDDED_INSTALL_SCRIPT}"
perl -0pi -e 's|readonly SB_PROJECT_DIR="/root/sing-box-vps"|readonly SB_PROJECT_DIR="'"${REMOTE_ROOT_DIR}/root/.sing-box-vps/runtime"'"|g' "${EMBEDDED_INSTALL_SCRIPT}"
bash "${REPO_ROOT}/tests/install_fixture_source_helper.sh" --isolate "${EMBEDDED_INSTALL_SCRIPT}"
mkdir -p "$(dirname "${INSTANCE_STATE_FILE}")"
cat > "${STATE_FILE}" <<'EOF'
CONFIG_SCHEMA_VERSION=2
DEFAULT_INSTANCE_ID=main
INSTANCE_IDS=main
REALITY_PUBLIC_KEY=public-key-from-state
EOF
cat > "${INSTANCE_STATE_FILE}" <<'EOF'
INSTANCE_ID=main
NODE_NAME=cc-us-stl+vless
PORT=9443
UUID=11111111-1111-4111-8111-111111111111
SNI=stale.example.com
EOF
cat > "${INDEX_FILE}" <<'EOF'
INSTALLED_PROTOCOLS=vless-reality
EOF
cat > "${CONFIG_FILE}" <<'EOF'
{
  "inbounds": [
    {
      "type": "vless",
      "listen_port": 9443,
      "users": [
        {
          "uuid": "11111111-1111-4111-8111-111111111111",
          "flow": "xtls-rprx-vision"
        }
      ],
      "tls": {
        "server_name": "stale.example.com",
        "reality": {
          "short_id": [
            "abcd1234"
          ]
        }
      }
    }
  ]
}
EOF

cat <<'EOF' > "${PAYLOAD_FILE}"
#!/usr/bin/env bash

VALID_REALITY_PRIVATE_KEY="IEwVBb_qLcYr1L_CTI5exTWbT7qRgZnr43xP8nC0dkM"
VALID_REALITY_PUBLIC_KEY="u9nRBiDRTmyxLQLkiVq-kYFPhRyeZkSo8p9c7s8Dfjo"

write_vless_state() {
  mkdir -p "$(dirname "${INSTANCE_STATE_FILE}")"
  cat > "${STATE_FILE}" <<STATE_EOF
CONFIG_SCHEMA_VERSION=2
DEFAULT_INSTANCE_ID=main
INSTANCE_IDS=main
REALITY_PUBLIC_KEY=public-key-from-state
STATE_EOF
  cat > "${INSTANCE_STATE_FILE}" <<STATE_EOF
INSTANCE_ID=main
NODE_NAME=cc-us-stl+vless
PORT=$(cat "${PORT_FILE}")
UUID=$(cat "${UUID_FILE}")
SNI=$(cat "${SNI_FILE}")
ALPN_MODE=off
TCP_FAST_OPEN=n
STATE_EOF
  cat > "${CONFIG_FILE}" <<CONFIG_EOF
{
  "inbounds": [
    {
      "type": "vless",
      "listen_port": $(cat "${PORT_FILE}"),
      "users": [
        {
          "uuid": "$(cat "${UUID_FILE}")",
          "flow": "xtls-rprx-vision"
        }
      ],
      "tls": {
        "server_name": "$(cat "${SNI_FILE}")",
        "reality": {
          "short_id": [
            "abcd1234"
          ]
        }
      }
    }
  ]
}
CONFIG_EOF
}

write_legacy_vless_state() {
  mkdir -p "$(dirname "${INSTANCE_STATE_FILE}")"
  cat > "${STATE_FILE}" <<STATE_EOF
CONFIG_SCHEMA_VERSION=2
DEFAULT_INSTANCE_ID=imported-1
INSTANCE_IDS=imported-1
REALITY_PRIVATE_KEY=${VALID_REALITY_PRIVATE_KEY}
REALITY_PUBLIC_KEY=${VALID_REALITY_PUBLIC_KEY}
STATE_EOF
  cat > "${INSTANCE_STATE_FILE}" <<STATE_EOF
INSTANCE_ID=imported-1
NODE_NAME=cc-us-stl+vless
PORT=$(cat "${PORT_FILE}")
UUID=$(cat "${UUID_FILE}")
SNI=$(cat "${SNI_FILE}")
ALPN_MODE=off
TCP_FAST_OPEN=n
STATE_EOF
  cat > "${INDEX_FILE}" <<'INDEX_EOF'
INSTALLED_PROTOCOLS=vless-reality
INDEX_EOF
  cat > "${CONFIG_FILE}" <<CONFIG_EOF
{
  "inbounds": [
    {
      "type": "vless",
      "tag": "legacy-vless-in",
      "listen_port": $(cat "${PORT_FILE}"),
      "users": [
        {
          "uuid": "$(cat "${UUID_FILE}")"
        }
      ],
      "tls": {
        "enabled": true,
        "server_name": "$(cat "${SNI_FILE}")",
        "reality": {
          "enabled": true,
          "handshake": {
            "server": "$(cat "${SNI_FILE}")",
            "server_port": 443
          },
          "private_key": "${VALID_REALITY_PRIVATE_KEY}",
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
CONFIG_EOF
}

write_anytls_state() {
  mkdir -p "$(dirname "${ANYTLS_STATE_FILE}")"
  cat > "${ANYTLS_STATE_FILE}" <<'STATE_EOF'
PORT=9443
DOMAIN=anytls.example.com
PASSWORD=anytls-pass
USER_NAME=anytls-user
TLS_MODE=manual
STATE_EOF
  cat > "${CONFIG_FILE}" <<'CONFIG_EOF'
{
  "inbounds": [
    {
      "type": "anytls",
      "listen_port": 9443,
      "users": [
        {
          "name": "anytls-user",
          "password": "anytls-pass"
        }
      ],
      "tls": {
        "server_name": "anytls.example.com"
      }
    }
  ]
}

CONFIG_EOF
}

write_socks_state() {
  mkdir -p "$(dirname "${SOCKS_STORE_FILE}")"
  printf 'INSTALLED=1\nCONFIG_SCHEMA_VERSION=2\n' > "${SOCKS_STATE_FILE}"
  cat > "${SOCKS_STORE_FILE}" <<'STATE_EOF'
{
  "schema_version": 1,
  "protocol": "socks",
  "revision": 1,
  "default_instance_id": "main",
  "instances": [
    {
      "id": "main",
      "name": "SOCKS verification",
      "tag": "socks-in",
      "listen": {"address": "::", "port": 1081},
      "authentication": {"enabled": true, "username": "socks-user", "password": "socks-pass"},
      "outbound_policy": "default",
      "dependencies": []
    }
  ]
}
STATE_EOF
  cat > "${CONFIG_FILE}" <<'CONFIG_EOF'
{
  "inbounds": [
    {
      "type": "socks",
      "tag": "socks-in",
      "listen": "::",
      "listen_port": 1081,
      "users": [{"username": "socks-user", "password": "socks-pass"}]
    }
  ]
}
CONFIG_EOF
}

write_http_state() {
  mkdir -p "$(dirname "${HTTP_STORE_FILE}")"
  printf 'INSTALLED=1\nCONFIG_SCHEMA_VERSION=2\n' > "${HTTP_STATE_FILE}"
  cat > "${HTTP_STORE_FILE}" <<'STATE_EOF'
{
  "schema_version": 1,
  "protocol": "http",
  "revision": 1,
  "default_instance_id": "main",
  "instances": [{
    "id": "main",
    "name": "HTTP verification",
    "tag": "http-in",
    "listen": {"address": "::", "port": 1082, "tcp_fast_open": true},
    "authentication": {"enabled": true, "username": "http-user", "password": "http-pass"},
    "outbound_policy": "default",
    "tls": {"enabled": false},
    "dependencies": []
  }]
}
STATE_EOF
  cat > "${CONFIG_FILE}" <<'CONFIG_EOF'
{
  "inbounds": [{
    "type": "http",
    "tag": "http-in",
    "listen": "::",
    "listen_port": 1082,
    "users": [{"username": "http-user", "password": "http-pass"}]
  }]
}
CONFIG_EOF
}

write_shadowsocks_state() {
  mkdir -p "$(dirname "${SHADOWSOCKS_STORE_FILE}")"
  printf 'INSTALLED=1\nCONFIG_SCHEMA_VERSION=2\n' > "${SHADOWSOCKS_STATE_FILE}"
  cat > "${SHADOWSOCKS_STORE_FILE}" <<'STATE_EOF'
{
  "schema_version": 1,
  "protocol": "shadowsocks",
  "revision": 1,
  "default_instance_id": "main",
  "instances": [{
    "id": "main",
    "name": "Shadowsocks verification",
    "tag": "ss-in",
    "listen": {"address": "::", "port": 1083, "network": ["tcp", "udp"], "tcp_fast_open": true},
    "authentication": {"method": "2022-blake3-aes-128-gcm", "password": "MDEyMzQ1Njc4OWFiY2RlZg==", "users": []},
    "outbound_policy": "default",
    "dependencies": []
  }]
}
STATE_EOF
  cat > "${CONFIG_FILE}" <<'CONFIG_EOF'
{
  "inbounds": [{
    "type": "shadowsocks",
    "tag": "ss-in",
    "listen": "::",
    "listen_port": 1083,
    "network": ["tcp", "udp"],
    "method": "2022-blake3-aes-128-gcm",
    "password": "MDEyMzQ1Njc4OWFiY2RlZg==",
    "users": []
  }]
}
CONFIG_EOF
  chmod 600 "${SHADOWSOCKS_STORE_FILE}"
}

write_trojan_state() {
  local certificate_path=${1:-/root/.sing-box-vps/runtime/trojan.crt}
  local key_path=${2:-/root/.sing-box-vps/runtime/trojan.key}
  mkdir -p "$(dirname "${TROJAN_STORE_FILE}")"
  printf 'INSTALLED=1\nCONFIG_SCHEMA_VERSION=2\n' > "${TROJAN_STATE_FILE}"
  cat > "${TROJAN_STORE_FILE}" <<STATE_EOF
{
  "schema_version": 1,
  "protocol": "trojan",
  "revision": 1,
  "default_instance_id": "main",
  "instances": [{
    "id": "main",
    "name": "Trojan verification",
    "tag": "trojan-in",
    "listen": {"address": "::", "port": 1084, "tcp_fast_open": true},
    "authentication": {"users": [
      {"name": "first", "password": "trojan-first-password"},
      {"name": "second", "password": "trojan-second-password"}
    ]},
    "tls": {"enabled": true, "server_name": "trojan.verification.invalid",
      "certificate_path": "${certificate_path}", "key_path": "${key_path}"},
    "transport": {"type": "none"},
    "client_trust": "certificate",
    "outbound_policy": "default",
    "dependencies": []
  }]
}
STATE_EOF
  cat > "${CONFIG_FILE}" <<CONFIG_EOF
{
  "inbounds": [{
    "type": "trojan",
    "tag": "trojan-in",
    "listen": "::",
    "listen_port": 1084,
    "users": [
      {"name": "first", "password": "trojan-first-password"},
      {"name": "second", "password": "trojan-second-password"}
    ],
    "tls": {"enabled": true, "server_name": "trojan.verification.invalid",
      "certificate_path": "${certificate_path}", "key_path": "${key_path}"}
  }]
}
CONFIG_EOF
  chmod 600 "${TROJAN_STORE_FILE}"
}

reset_runtime_artifacts() {
  printf '0\n' > "${CONFIG_PRESENT_FILE}"
  printf '0\n' > "${SERVICE_FILE_PRESENT_FILE}"
  printf '0\n' > "${SBV_PRESENT_FILE}"
  printf '0\n' > "${SERVICE_ACTIVE_FILE}"
  rm -f "${CONFIG_FILE}"
  rm -rf "${PROTOCOLS_DIR}"
}

install_runtime_artifacts() {
  printf '1\n' > "${CONFIG_PRESENT_FILE}"
  printf '1\n' > "${SERVICE_FILE_PRESENT_FILE}"
  printf '1\n' > "${SBV_PRESENT_FILE}"
  printf '1\n' > "${SERVICE_ACTIVE_FILE}"
  write_vless_state
  cat > "${INDEX_FILE}" <<'INDEX_EOF'
INSTALLED_PROTOCOLS=vless-reality
INDEX_EOF
}

verification_prepare_remote_local_tree() {
  : "${VERIFY_REMOTE_INSTALL_SCRIPT:?VERIFY_REMOTE_INSTALL_SCRIPT is required}"
  : "${VERIFY_REMOTE_UNINSTALL_SCRIPT:?VERIFY_REMOTE_UNINSTALL_SCRIPT is required}"
  VERIFY_REMOTE_LOCAL_TREE_DIR="$(dirname "${CALLS_FILE}")/remote-local-tree"
  mkdir -p "${VERIFY_REMOTE_LOCAL_TREE_DIR}"
  export VERIFY_REMOTE_LOCAL_TREE_DIR
}

verification_cleanup_remote_local_tree() {
  rm -rf "${VERIFY_REMOTE_LOCAL_TREE_DIR:-}"
  unset VERIFY_REMOTE_LOCAL_TREE_DIR
}

next_install_uuid() {
  local install_count
  install_count=$(cat "${INSTALL_COUNT_FILE}")
  install_count=$((install_count + 1))
  printf '%s\n' "${install_count}" > "${INSTALL_COUNT_FILE}"

  case "${install_count}" in
    1)
      printf '33333333-3333-4333-8333-333333333333\n'
      ;;
    2)
      printf '44444444-4444-4444-8444-444444444444\n'
      ;;
    *)
      printf '55555555-5555-4555-8555-555555555555\n'
      ;;
  esac
}

assert_input_sequence() {
  local target=$1
  shift
  local expected_lines=("$@")
  local actual_lines=()
  local index

  mapfile -t actual_lines

  if [[ "${#actual_lines[@]}" -ne "${#expected_lines[@]}" ]]; then
    printf 'unexpected input count for %s: expected %s, got %s\n' \
      "${target}" "${#expected_lines[@]}" "${#actual_lines[@]}" >&2
    return 1
  fi

  for index in "${!expected_lines[@]}"; do
    if [[ "${actual_lines[$index]}" != "${expected_lines[$index]}" ]]; then
      printf 'unexpected input for %s at line %s: expected <%s>, got <%s>\n' \
        "${target}" "$((index + 1))" "${expected_lines[$index]}" "${actual_lines[$index]}" >&2
      return 1
    fi
  done
}

bash() {
  local target=${1:-}
  shift || true

  printf 'bash:%s %s\n' "${target}" "$*" >> "${CALLS_FILE}"

  case "${target}" in
    "${VERIFY_REMOTE_INSTALL_SCRIPT:-__missing_install__}")
      if [[ "$#" -eq 10 && "$*" == 'agent instance delete http --json --yes --expected-revision 1 --id main' ]]; then
        "${REAL_JQ}" -e '.protocol=="http" and .revision==1 and .default_instance_id=="main" and
          (.instances|length)==1 and .instances[0].id=="main"' "${HTTP_STORE_FILE}" >/dev/null || return 1
        "${REAL_JQ}" '.revision=2 | .default_instance_id="" | .instances=[]' \
          "${HTTP_STORE_FILE}" > "${HTTP_STORE_FILE}.next" || return 1
        mv "${HTTP_STORE_FILE}.next" "${HTTP_STORE_FILE}" || return 1
        "${REAL_JQ}" '.inbounds=[]' "${CONFIG_FILE}" > "${CONFIG_FILE}.next" || return 1
        mv "${CONFIG_FILE}.next" "${CONFIG_FILE}" || return 1
        rm -f "${HTTP_STATE_FILE}" || return 1
        printf 'INSTALLED_PROTOCOLS=\nPROTOCOL_STATE_VERSION=1\n' > "${INDEX_FILE}"
        printf '{"ok":true,"revision":2}\n'
        return 0
      fi
      if [[ "$#" -eq 0 ]]; then
        mapfile -t actual_lines
        if [[ "${actual_lines[0]:-}" == 1 && "${actual_lines[1]:-}" == 0 ]]; then
          [[ "${#actual_lines[@]}" -eq 3 && "${actual_lines[2]}" == 0 ]] || return 1
          [[ ! -e "${INDEX_FILE}" && ! -e "${HTTP_STATE_FILE}" ]] || return 1
          "${REAL_JQ}" -e '.protocol=="http" and .revision==2 and .instances==[]' \
            "${HTTP_STORE_FILE}" >/dev/null || return 1
          printf '当前已安装协议: 无\n'
          return 0
        fi
        if [[ "${actual_lines[0]:-}" == 1 && "${actual_lines[1]:-}" == 6 ]]; then
          [[ "${#actual_lines[@]}" -eq 12 ]] || return 1
          [[ "${actual_lines[2]}" == 'Recreated HTTP' && "${actual_lines[3]}" == main &&
             "${actual_lines[4]}" == http-in && "${actual_lines[5]}" == 127.0.0.1 &&
             "${actual_lines[6]}" == 1082 && "${actual_lines[7]}" == y &&
             "${actual_lines[8]}" == http-user && "${actual_lines[9]}" == http-pass &&
             "${actual_lines[10]}" == n && "${actual_lines[11]}" == 0 ]] || return 1
          [[ ! -e "${INDEX_FILE}" && ! -e "${HTTP_STATE_FILE}" ]] || return 1
          "${REAL_JQ}" -e '.protocol=="http" and .revision==2 and .instances==[]' \
            "${HTTP_STORE_FILE}" >/dev/null || return 1
          write_http_state
          "${REAL_JQ}" --arg name "${actual_lines[2]}" '.revision=3 | .instances[0].name=$name | .instances[0].listen.address="127.0.0.1"' \
            "${HTTP_STORE_FILE}" > "${HTTP_STORE_FILE}.next" || return 1
          mv "${HTTP_STORE_FILE}.next" "${HTTP_STORE_FILE}" || return 1
          "${REAL_JQ}" '.inbounds[0].listen="127.0.0.1"' "${CONFIG_FILE}" > "${CONFIG_FILE}.next" || return 1
          mv "${CONFIG_FILE}.next" "${CONFIG_FILE}" || return 1
          printf 'INSTALLED_PROTOCOLS=http\nPROTOCOL_STATE_VERSION=1\n' > "${INDEX_FILE}"
          printf 'HTTP 实例已从 revision 2 重建。\n'
          return 0
        fi
        if [[ "${actual_lines[0]:-}" == "1" && "${actual_lines[1]:-}" == "1" ]]; then
          if [[ "${#actual_lines[@]}" -ne 2 && "${#actual_lines[@]}" -ne 3 ]]; then
            printf 'unexpected takeover input count for %s: %s\n' "${target}" "${#actual_lines[@]}" >&2
            return 1
          fi
          if [[ "${#actual_lines[@]}" -eq 3 && "${actual_lines[2]}" != "0" ]]; then
            printf 'unexpected takeover trailing input for %s: %s\n' "${target}" "${actual_lines[2]}" >&2
            return 1
          fi
          printf '443\n' > "${PORT_FILE}"
          printf '11111111-1111-1111-1111-111111111111\n' > "${UUID_FILE}"
          printf 'www.cloudflare.com\n' > "${SNI_FILE}"
          printf '1\n' > "${CONFIG_PRESENT_FILE}"
          printf '1\n' > "${SERVICE_FILE_PRESENT_FILE}"
          printf '1\n' > "${SBV_PRESENT_FILE}"
          printf '1\n' > "${SERVICE_ACTIVE_FILE}"
          write_legacy_vless_state
          return 0
        fi

        if [[ "${actual_lines[2]:-}" == "1" ]]; then
          if [[ "${#actual_lines[@]}" -ne 12 ]]; then
            printf 'unexpected vless install input count: %s\n' "${#actual_lines[@]}" >&2
            return 1
          fi
          [[ "${actual_lines[0]}" == "1" ]]
          [[ "${actual_lines[1]}" == "" ]]
          [[ "${actual_lines[2]}" == "1" ]]
          [[ "${actual_lines[3]}" == "1" ]]
          [[ "${actual_lines[4]}" == "" ]]
          [[ "${actual_lines[5]}" == "443" ]]
          [[ "${actual_lines[6]}" == "2" ]]
          [[ "${actual_lines[7]}" == "www.cloudflare.com" ]]
          [[ "${actual_lines[8]}" == "n" ]]
          [[ "${actual_lines[9]}" == "1" ]]
          [[ "${actual_lines[10]}" == "n" ]]
          [[ "${actual_lines[11]}" == "0" ]]
          printf '443\n' > "${PORT_FILE}"
          next_install_uuid > "${UUID_FILE}"
          printf 'www.cloudflare.com\n' > "${SNI_FILE}"
          install_runtime_artifacts
          return 0
        fi

        if [[ "${actual_lines[2]:-}" == "4" ]]; then
          if [[ "${#actual_lines[@]}" -ne 12 ]]; then
            printf 'unexpected anytls install input count: %s\n' "${#actual_lines[@]}" >&2
            return 1
          fi
          [[ "${actual_lines[0]}" == "1" ]]
          [[ "${actual_lines[1]}" == "" ]]
          [[ "${actual_lines[2]}" == "4" ]]
          [[ "${actual_lines[3]}" == "anytls.example.com" ]]
          [[ "${actual_lines[4]}" == "y" ]]
          [[ "${actual_lines[5]}" == "9443" ]]
          [[ "${actual_lines[6]}" == "anytls-user" ]]
          [[ "${actual_lines[7]}" == "anytls-pass" ]]
          [[ "${actual_lines[8]}" == "2" ]]
          [[ -n "${actual_lines[9]}" ]]
          [[ -n "${actual_lines[10]}" ]]
          [[ "${actual_lines[11]}" == "0" ]]
          printf '9443\n' > "${PORT_FILE}"
          printf '1\n' > "${CONFIG_PRESENT_FILE}"
          printf '1\n' > "${SERVICE_FILE_PRESENT_FILE}"
          printf '1\n' > "${SBV_PRESENT_FILE}"
          printf '1\n' > "${SERVICE_ACTIVE_FILE}"
          write_anytls_state
          cat > "${INDEX_FILE}" <<'INDEX_EOF'
INSTALLED_PROTOCOLS=anytls
INDEX_EOF
          return 0
        fi

        if [[ "${actual_lines[2]:-}" == "5" ]]; then
          if [[ "${#actual_lines[@]}" -ne 8 ]]; then
            printf 'unexpected socks install input count: %s\n' "${#actual_lines[@]}" >&2
            return 1
          fi
          [[ "${actual_lines[0]}" == "1" ]]
          [[ "${actual_lines[1]}" == "" ]]
          [[ "${actual_lines[2]}" == "5" ]]
          [[ "${actual_lines[3]}" == "1081" ]]
          [[ "${actual_lines[4]}" == "y" ]]
          [[ "${actual_lines[5]}" == "socks-user" ]]
          [[ "${actual_lines[6]}" == "socks-pass" ]]
          [[ "${actual_lines[7]}" == "0" ]]
          printf '1081\n' > "${PORT_FILE}"
          printf '1\n' > "${CONFIG_PRESENT_FILE}"
          printf '1\n' > "${SERVICE_FILE_PRESENT_FILE}"
          printf '1\n' > "${SBV_PRESENT_FILE}"
          printf '1\n' > "${SERVICE_ACTIVE_FILE}"
          write_socks_state
          cat > "${INDEX_FILE}" <<'INDEX_EOF'
INSTALLED_PROTOCOLS=socks
INDEX_EOF
          return 0
        fi

        if [[ "${actual_lines[2]:-}" == "6" ]]; then
          if [[ "${#actual_lines[@]}" -ne 9 ]]; then
            printf 'unexpected http install input count: %s\n' "${#actual_lines[@]}" >&2
            return 1
          fi
          [[ "${actual_lines[0]}" == "1" ]]
          [[ "${actual_lines[1]}" == "" ]]
          [[ "${actual_lines[2]}" == "6" ]]
          [[ "${actual_lines[3]}" == "1082" ]]
          [[ "${actual_lines[4]}" == "y" ]]
          [[ "${actual_lines[5]}" == "http-user" ]]
          [[ "${actual_lines[6]}" == "http-pass" ]]
          [[ "${actual_lines[7]}" == "n" ]]
          [[ "${actual_lines[8]}" == "0" ]]
          printf '1082\n' > "${PORT_FILE}"
          printf '1\n' > "${CONFIG_PRESENT_FILE}"
          printf '1\n' > "${SERVICE_FILE_PRESENT_FILE}"
          printf '1\n' > "${SBV_PRESENT_FILE}"
          printf '1\n' > "${SERVICE_ACTIVE_FILE}"
          write_http_state
          cat > "${INDEX_FILE}" <<'INDEX_EOF'
INSTALLED_PROTOCOLS=http
INDEX_EOF
          return 0
        fi

        if [[ "${actual_lines[2]:-}" == "7" ]]; then
          if [[ "${#actual_lines[@]}" -ne 9 ]]; then
            printf 'unexpected shadowsocks install input count: %s\n' "${#actual_lines[@]}" >&2
            return 1
          fi
          [[ "${actual_lines[0]}" == "1" ]]
          [[ "${actual_lines[1]}" == "" ]]
          [[ "${actual_lines[2]}" == "7" ]]
          [[ "${actual_lines[3]}" == "1083" ]]
          [[ "${actual_lines[4]}" == "" ]]
          [[ "${actual_lines[5]}" == "n" ]]
          [[ "${actual_lines[6]}" == "MDEyMzQ1Njc4OWFiY2RlZg==" ]]
          [[ "${actual_lines[7]}" == "1" ]]
          [[ "${actual_lines[8]}" == "0" ]]
          printf '1083\n' > "${PORT_FILE}"
          printf '1\n' > "${CONFIG_PRESENT_FILE}"
          printf '1\n' > "${SERVICE_FILE_PRESENT_FILE}"
          printf '1\n' > "${SBV_PRESENT_FILE}"
          printf '1\n' > "${SERVICE_ACTIVE_FILE}"
          write_shadowsocks_state
          cat > "${INDEX_FILE}" <<'INDEX_EOF'
INSTALLED_PROTOCOLS=shadowsocks
INDEX_EOF
          return 0
        fi

        if [[ "${actual_lines[2]:-}" == "8" ]]; then
          if [[ "${#actual_lines[@]}" -ne 16 ]]; then
            printf 'unexpected trojan install input count: %s\n' "${#actual_lines[@]}" >&2
            return 1
          fi
          [[ "${actual_lines[0]}" == "1" ]]
          [[ "${actual_lines[1]}" == "" ]]
          [[ "${actual_lines[2]}" == "8" ]]
          [[ "${actual_lines[3]}" == "1084" ]]
          [[ "${actual_lines[4]}" == "2" ]]
          [[ "${actual_lines[5]}" == "first" ]]
          [[ "${actual_lines[6]}" == "trojan-first-password" ]]
          [[ "${actual_lines[7]}" == "second" ]]
          [[ "${actual_lines[8]}" == "trojan-second-password" ]]
          [[ "${actual_lines[9]}" == "y" ]]
          [[ -n "${actual_lines[10]}" ]]
          [[ -n "${actual_lines[11]}" ]]
          [[ "${actual_lines[12]}" == "trojan.verification.invalid" ]]
          [[ "${actual_lines[13]}" == "1" ]]
          [[ "${actual_lines[14]}" == "1" ]]
          [[ "${actual_lines[15]}" == "0" ]]
          printf '1084\n' > "${PORT_FILE}"
          printf '1\n' > "${CONFIG_PRESENT_FILE}"
          printf '1\n' > "${SERVICE_FILE_PRESENT_FILE}"
          printf '1\n' > "${SBV_PRESENT_FILE}"
          printf '1\n' > "${SERVICE_ACTIVE_FILE}"
          write_trojan_state "${actual_lines[10]}" "${actual_lines[11]}"
          cat > "${INDEX_FILE}" <<'INDEX_EOF'
INSTALLED_PROTOCOLS=trojan
INDEX_EOF
          return 0
        fi

        printf 'unexpected install input: %s\n' "${actual_lines[*]:-}" >&2
        return 1
      fi
      if [[ "${1:-}" == "--internal-uninstall-purge" && "${2:-}" == "--yes" ]]; then
        reset_runtime_artifacts
        return 0
      fi
      printf 'unexpected install.sh call: %s\n' "$*" >&2
      return 1
      ;;
    /usr/local/bin/sbv)
      if [[ "${1:-}" == agent && "${2:-}" == links && "${3:-}" == --json ]]; then
        printf '%s\n' '{"ok":true,"nodes":[{"protocol":"vless-reality","name":"cc-us-stl+vless","instance_id":"imported-1","links":{"vless":"vless://fixture@127.0.0.1:443"}}]}'
        return 0
      fi
      mapfile -t actual_lines

      if [[ "${actual_lines[0]:-}" == "2" ]]; then
        if [[ "${#actual_lines[@]}" -ne 12 ]]; then
          printf 'unexpected update input count for %s: %s\n' "${target}" "${#actual_lines[@]}" >&2
          return 1
        fi
        [[ "${actual_lines[1]}" == "1" ]]
        [[ "${actual_lines[2]}" == "1" ]]
        [[ "${actual_lines[3]}" == "" ]]
        [[ "${actual_lines[4]}" == "8443" ]]
        [[ "${actual_lines[5]}" == "22222222-2222-4222-8222-222222222222" ]]
        [[ "${actual_lines[6]}" == "3" ]]
        [[ "${actual_lines[7]}" == "www.apple.com" ]]
        [[ "${actual_lines[8]}" == "" ]]
        [[ "${actual_lines[9]}" == "1" ]]
        [[ "${actual_lines[10]}" == "n" ]]
        [[ "${actual_lines[11]}" == "0" ]]
        printf '8443\n' > "${PORT_FILE}"
        printf '22222222-2222-4222-8222-222222222222\n' > "${UUID_FILE}"
        printf 'www.apple.com\n' > "${SNI_FILE}"
        write_vless_state
        return 0
      fi

      if [[ "${actual_lines[0]:-}" == "9" && "${actual_lines[1]:-}" == "0" ]]; then
        printf '运行状态摘要：\nsing-box: active\nWarp: 未开启\n配置文件: /root/.sing-box-vps/runtime/config.json\n'
        return 0
      fi

      printf 'unexpected sbv input: %s\n' "${actual_lines[*]:-}" >&2
      return 1
      ;;
    "${VERIFY_REMOTE_UNINSTALL_SCRIPT:-__missing_uninstall__}")
      if [[ "${1:-}" == --keep-config ]]; then
        return 1
      fi
      local confirmation=''
      read -r confirmation || return 1
      printf 'uninstall-confirm:%s\n' "${confirmation}" >> "${CALLS_FILE}"
      case "${confirmation}" in
        n) return 0 ;;
        y) reset_runtime_artifacts; return 0 ;;
        *) return 1 ;;
      esac
      ;;
    /root/Clouds/sing-box-vps/install.sh|/root/Clouds/sing-box-vps/uninstall.sh)
      printf 'unexpected stale remote checkout path: %s\n' "${target}" >&2
      return 1
      ;;
  esac

  command bash "${target}" "$@"
}

test() {
  printf 'test:%s|%s|%s\n' "${1:-}" "${2:-}" "${3:-}" >> "${ASSERT_LOG_FILE}"

  if [[ "${1:-}" == "-f" && "${2:-}" == "/root/.sing-box-vps/runtime/config.json" ]]; then
    [[ $(cat "${CONFIG_PRESENT_FILE}") == "1" ]]
    return
  fi

  if [[ "${1:-}" == "-f" && "${2:-}" == "/etc/systemd/system/sing-box.service" ]]; then
    [[ $(cat "${SERVICE_FILE_PRESENT_FILE}") == "1" ]]
    return
  fi

  if [[ "${1:-}" == "-f" && "${2:-}" == "/root/.sing-box-vps/runtime/protocols/vless-reality.env" ]]; then
    [[ -f "${STATE_FILE}" ]]
    return
  fi

  if [[ "${1:-}" == "-f" && ( "${2:-}" == "/root/.sing-box-vps/runtime/protocols/vless-reality.d/main.env" || "${2:-}" == "/root/.sing-box-vps/runtime/protocols/vless-reality.d/imported-1.env" ) ]]; then
    [[ -f "${INSTANCE_STATE_FILE}" ]]
    return
  fi

  if [[ "${1:-}" == "-f" && "${2:-}" == "/root/.sing-box-vps/runtime/protocols/anytls.env" ]]; then
    [[ -f "${ANYTLS_STATE_FILE}" ]]
    return
  fi

  if [[ "${1:-}" == "-f" && "${2:-}" == "/root/.sing-box-vps/runtime/protocols/socks.env" ]]; then
    [[ -f "${SOCKS_STATE_FILE}" ]]
    return
  fi

  if [[ "${1:-}" == "-f" && "${2:-}" == "/root/.sing-box-vps/runtime/protocols/instances/socks.json" ]]; then
    [[ -f "${SOCKS_STORE_FILE}" ]]
    return
  fi

  if [[ "${1:-}" == "-f" && "${2:-}" == "/root/.sing-box-vps/runtime/protocols/http.env" ]]; then
    [[ -f "${HTTP_STATE_FILE}" ]]
    return
  fi

  if [[ "${1:-}" == "-f" && "${2:-}" == "/root/.sing-box-vps/runtime/protocols/instances/http.json" ]]; then
    [[ -f "${HTTP_STORE_FILE}" ]]
    return
  fi

  if [[ "${1:-}" == "-f" && "${2:-}" == "/root/.sing-box-vps/runtime/protocols/shadowsocks.env" ]]; then
    [[ -f "${SHADOWSOCKS_STATE_FILE}" ]]
    return
  fi

  if [[ "${1:-}" == "-f" && "${2:-}" == "/root/.sing-box-vps/runtime/protocols/instances/shadowsocks.json" ]]; then
    [[ -f "${SHADOWSOCKS_STORE_FILE}" ]]
    return
  fi

  if [[ "${1:-}" == "-f" && "${2:-}" == "/root/.sing-box-vps/runtime/protocols/trojan.env" ]]; then
    [[ -f "${TROJAN_STATE_FILE}" ]]
    return
  fi

  if [[ "${1:-}" == "-f" && "${2:-}" == "/root/.sing-box-vps/runtime/protocols/instances/trojan.json" ]]; then
    [[ -f "${TROJAN_STORE_FILE}" ]]
    return
  fi

  if [[ "${1:-}" == "-f" && "${2:-}" == "/root/.sing-box-vps/runtime/protocols/index.env" ]]; then
    [[ -f "${INDEX_FILE}" ]]
    return
  fi


  if [[ "${1:-}" == "-d" && "${2:-}" == "/root/.sing-box-vps/runtime/protocols" ]]; then
    [[ -d "${PROTOCOLS_DIR}" ]]
    return
  fi

  if [[ "${1:-}" == "!" && "${2:-}" == "-e" && "${3:-}" == "/root/.sing-box-vps/runtime/protocols/index.env" ]]; then
    [[ ! -e "${INDEX_FILE}" ]]
    return
  fi

  if [[ "${1:-}" == "-x" && "${2:-}" == "/usr/local/bin/sbv" ]]; then
    [[ $(cat "${SBV_PRESENT_FILE}") == "1" ]]
    return
  fi

  if [[ "${1:-}" == "!" && "${2:-}" == "-e" && "${3:-}" == "/root/.sing-box-vps/runtime/config.json" ]]; then
    [[ $(cat "${CONFIG_PRESENT_FILE}") == "0" ]]
    return
  fi

  if [[ "${1:-}" == "!" && "${2:-}" == "-e" && "${3:-}" == "/etc/systemd/system/sing-box.service" ]]; then
    [[ $(cat "${SERVICE_FILE_PRESENT_FILE}") == "0" ]]
    return
  fi

  if [[ "${1:-}" == "!" && "${2:-}" == "-e" && "${3:-}" == "/usr/local/bin/sbv" ]]; then
    [[ $(cat "${SBV_PRESENT_FILE}") == "0" ]]
    return
  fi

  if [[ "${1:-}" == "!" && "${2:-}" == "-f" && "${3:-}" == "/root/.sing-box-vps/runtime/protocols/index.env" ]]; then
    [[ ! -f "${INDEX_FILE}" ]]
    return
  fi

  builtin test "$@"
}

jq() {
  local args=("$@")
  local last_index=$(( $# - 1 ))

  printf 'jq:%s|%s|%s\n' "${1:-}" "${2:-}" "${3:-}" >> "${ASSERT_LOG_FILE}"

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/config.json" ]]; then
    args[$last_index]="${CONFIG_FILE}"
  fi


  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/instances/socks.json" ]]; then
    args[$last_index]="${SOCKS_STORE_FILE}"
  fi

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/instances/http.json" ]]; then
    args[$last_index]="${HTTP_STORE_FILE}"
  fi

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/instances/shadowsocks.json" ]]; then
    args[$last_index]="${SHADOWSOCKS_STORE_FILE}"
  fi

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/instances/trojan.json" ]]; then
    args[$last_index]="${TROJAN_STORE_FILE}"
  fi

  command "${REAL_JQ}" "${args[@]}"
}

sed() {
  local args=("$@")
  local last_index=$(( $# - 1 ))

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/vless-reality.env" ]]; then
    args[$last_index]="${STATE_FILE}"
  fi

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/vless-reality.d/main.env" || "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/vless-reality.d/imported-1.env" ]]; then
    args[$last_index]="${INSTANCE_STATE_FILE}"
  fi

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/anytls.env" ]]; then
    args[$last_index]="${ANYTLS_STATE_FILE}"
  fi

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/socks.env" ]]; then
    args[$last_index]="${SOCKS_STATE_FILE}"
  fi

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/http.env" ]]; then
    args[$last_index]="${HTTP_STATE_FILE}"
  fi

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/shadowsocks.env" ]]; then
    args[$last_index]="${SHADOWSOCKS_STATE_FILE}"
  fi

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/trojan.env" ]]; then
    args[$last_index]="${TROJAN_STATE_FILE}"
  fi

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/instances/socks.json" ]]; then
    args[$last_index]="${SOCKS_STORE_FILE}"
  fi

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/instances/trojan.json" ]]; then
    args[$last_index]="${TROJAN_STORE_FILE}"
  fi

  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/index.env" ]]; then
    args[$last_index]="${INDEX_FILE}"
  fi

  command sed "${args[@]}"
}

cp() {
  local args=("$@")
  local source_index=$(( ${#args[@]} - 2 ))

  if [[ "${args[$source_index]}" == "/root/.sing-box-vps/runtime/config.json" ]]; then
    args[$source_index]="${CONFIG_FILE}"
  fi

  if [[ "${args[$source_index]}" == "/root/.sing-box-vps/runtime/protocols/." ]]; then
    args[$source_index]="${PROTOCOLS_DIR}/."
  fi


  command cp "${args[@]}"
}

cmp() {
  local arg args=()
  for arg in "$@"; do
    case "${arg}" in
      /root/.sing-box-vps/runtime/config.json) args+=("${CONFIG_FILE}") ;;
      *) args+=("${arg}") ;;
    esac
  done
  command cmp "${args[@]}"
}

rm() {
  local arg args=()
  for arg in "$@"; do
    case "${arg}" in
      /root/.sing-box-vps/runtime/protocols/index.env) args+=("${INDEX_FILE}") ;;
      *) args+=("${arg}") ;;
    esac
  done
  command rm "${args[@]}"
}

grep() {
  local args=("$@")
  local last_index=$(( $# - 1 ))

  printf 'grep:%s\n' "$*" >> "${ASSERT_LOG_FILE}"

  if [[ "${args[$last_index]}" == "/root/.sing-box-vps/runtime/protocols/vless-reality.env" ]]; then
    args[$last_index]="${STATE_FILE}"
  fi

  if [[ "${args[$last_index]}" == "/root/.sing-box-vps/runtime/protocols/vless-reality.d/main.env" || "${args[$last_index]}" == "/root/.sing-box-vps/runtime/protocols/vless-reality.d/imported-1.env" ]]; then
    args[$last_index]="${INSTANCE_STATE_FILE}"
  fi

  if [[ "${args[$last_index]}" == "/root/.sing-box-vps/runtime/protocols/anytls.env" ]]; then
    args[$last_index]="${ANYTLS_STATE_FILE}"
  fi

  if [[ "${args[$last_index]}" == "/root/.sing-box-vps/runtime/protocols/socks.env" ]]; then
    args[$last_index]="${SOCKS_STATE_FILE}"
  fi

  if [[ "${args[$last_index]}" == "/root/.sing-box-vps/runtime/protocols/instances/socks.json" ]]; then
    args[$last_index]="${SOCKS_STORE_FILE}"
  fi

  if [[ "${args[$last_index]}" == "/root/.sing-box-vps/runtime/protocols/http.env" ]]; then
    args[$last_index]="${HTTP_STATE_FILE}"
  fi

  if [[ "${args[$last_index]}" == "/root/.sing-box-vps/runtime/protocols/instances/http.json" ]]; then
    args[$last_index]="${HTTP_STORE_FILE}"
  fi

  if [[ "${args[$last_index]}" == "/root/.sing-box-vps/runtime/protocols/shadowsocks.env" ]]; then
    args[$last_index]="${SHADOWSOCKS_STATE_FILE}"
  fi

  if [[ "${args[$last_index]}" == "/root/.sing-box-vps/runtime/protocols/trojan.env" ]]; then
    args[$last_index]="${TROJAN_STATE_FILE}"
  fi

  if [[ "${args[$last_index]}" == "/root/.sing-box-vps/runtime/protocols/instances/shadowsocks.json" ]]; then
    args[$last_index]="${SHADOWSOCKS_STORE_FILE}"
  fi

  if [[ "${args[$last_index]}" == "/root/.sing-box-vps/runtime/protocols/instances/trojan.json" ]]; then
    args[$last_index]="${TROJAN_STORE_FILE}"
  fi

  if [[ "${args[$last_index]}" == "/root/.sing-box-vps/runtime/protocols/index.env" ]]; then
    args[$last_index]="${INDEX_FILE}"
  fi

  command grep "${args[@]}"
}

stat() {
  local args=("$@")
  local last_index=$(( $# - 1 ))
  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/instances/socks.json" ]]; then
    printf '600\n'
    return 0
  fi
  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/instances/http.json" ]]; then
    printf '600\n'
    return 0
  fi
  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/instances/shadowsocks.json" ]]; then
    printf '600\n'
    return 0
  fi
  if [[ "${args[$last_index]:-}" == "/root/.sing-box-vps/runtime/protocols/instances/trojan.json" ]]; then
    printf '600\n'
    return 0
  fi
  command stat "$@"
}

sha256sum() {
  if [[ "$#" -eq 1 && "$1" == /root/.sing-box-vps/runtime/config.json ]]; then
    command sha256sum "${CONFIG_FILE}"
    return
  fi
  command sha256sum "$@"
}

systemctl() {
  if [[ "${1:-}" == "is-active" && "${2:-}" == "--quiet" && "${3:-}" == "sing-box" ]]; then
    [[ $(cat "${SERVICE_ACTIVE_FILE}") == "1" ]]
    return
  fi

  if [[ "${1:-}" == "is-active" && "${2:-}" == "sing-box" ]]; then
    printf 'active\n'
    return 0
  fi

  if [[ "${1:-}" == "status" && "${2:-}" == "sing-box" ]]; then
    printf 'status ok\n'
    return 0
  fi

  printf 'unexpected systemctl call: %s\n' "$*" >&2
  return 1
}

sing-box() {
  case "${1:-}" in
    version)
      case "${VERIFY_CURRENT_SCENARIO:-}" in
        upgrade_rollback_1_13_to_1_14) printf 'sing-box version 1.13.18\n' ;;
        upgrade_1_13_to_1_14) printf 'sing-box version 1.14.11\n' ;;
        *) printf 'sing-box version 1.14.11\n' ;;
      esac
      return 0
      ;;
    check)
      printf 'config ok\n'
      return 0
      ;;
    run)
      printf '%s\n' "${BASHPID}" > "${PROBE_CLIENT_PID_FILE:?}"
      exec tail -f /dev/null
      ;;
    *)
      printf 'unexpected sing-box call: %s\n' "$*" >&2
      return 1
      ;;
  esac
}

curl() {
  printf '%s\n' "${VERIFY_PROTOCOL_PROBE_EXPECTED_MARKER:?}"
}

python3() {
  exec /usr/bin/python3 "$@"
}

journalctl() {
  printf 'journal ok\n'
}

ss() {
  printf 'LISTEN 0 0 127.0.0.1:%s 0.0.0.0:*\n' "$(cat "${PORT_FILE}")"
  if [[ -s "${PROBE_CLIENT_PID_FILE:?}" ]] && kill -0 "$(cat "${PROBE_CLIENT_PID_FILE}")" 2>/dev/null; then
    printf 'LISTEN 0 0 127.0.0.1:19080 0.0.0.0:*\n'
  fi
}
EOF

for scenario_file in "${REPO_ROOT}"/dev/verification/remote/scenarios/*.sh; do
  [[ -f "${scenario_file}" ]] || continue
  cat "${scenario_file}" >> "${PAYLOAD_FILE}"
  printf '\n' >> "${PAYLOAD_FILE}"
done

cat "${REPO_ROOT}/dev/verification/remote/entrypoint.sh" >> "${PAYLOAD_FILE}"
cat > "${PAYLOAD_FILE}.wrapper" <<'WRAP_EOF'
eval "$(declare -f verification_run_protocol_probes | sed '1s/verification_run_protocol_probes/verification_run_protocol_probes__original/')"
verification_run_protocol_probes() {
  if [[ ! -f "${VERIFY_REMOTE_INSTALL_SCRIPT:-}" ]]; then
    verification_prepare_remote_local_tree
  fi
  if [[ -f "${TROJAN_STORE_FILE:-}" ]]; then
    local certificate_path key_path server_name
    certificate_path=$(jq -r '.instances[] | select(.client_trust == "certificate") | .tls.certificate_path // empty' "${TROJAN_STORE_FILE}")
    if [[ -n "${certificate_path}" && ! -f "${certificate_path}" ]]; then
      key_path=$(jq -r '.instances[] | select(.client_trust == "certificate") | .tls.key_path // empty' "${TROJAN_STORE_FILE}")
      server_name=$(jq -r '.instances[] | select(.client_trust == "certificate") | .tls.server_name // "trojan.verification.invalid"' "${TROJAN_STORE_FILE}")
      mkdir -p "$(dirname "${certificate_path}")" "$(dirname "${key_path}")"
      openssl req -x509 -nodes -newkey rsa:2048 -days 1 \
        -subj "/CN=${server_name}" \
        -addext "subjectAltName=DNS:${server_name}" \
        -keyout "${key_path}" -out "${certificate_path}" >/dev/null 2>&1
      chmod 600 "${certificate_path}" "${key_path}"
    fi
  fi
  if [[ "${VERIFY_CURRENT_SCENARIO:-}" == "runtime_smoke" ]] &&
     [[ -f "${INDEX_FILE:-}" ]] && grep -Fqx 'INSTALLED_PROTOCOLS=trojan' "${INDEX_FILE}"; then
    write_shadowsocks_state
    cat > "${CONFIG_FILE}" <<'CONFIG_EOF'
{
  "inbounds": [
    {"type":"shadowsocks","tag":"ss-in","listen":"127.0.0.1","listen_port":1083,
     "network":["tcp","udp"],"method":"2022-blake3-aes-128-gcm",
     "password":"MDEyMzQ1Njc4OWFiY2RlZg==","users":[]},
    {"type":"trojan","tag":"trojan-in","listen":"127.0.0.1","listen_port":1084,
     "users":[{"name":"first","password":"trojan-first-password"}],
     "tls":{"enabled":true,"server_name":"trojan.verification.invalid"}}
  ]
}
CONFIG_EOF
    printf 'INSTALLED_PROTOCOLS=shadowsocks,trojan\n' > "${INDEX_FILE}"
    printf '1083\n' > "${PORT_FILE}"
  fi
  verification_run_protocol_probes__original "$@"
}

verification_scenario_fresh_install_vmess() {
  printf 'SCENARIO=fresh_install_vmess\n'
  printf '%s\n' "${VERIFY_CURRENT_SCENARIO}" >> "${REMOTE_DISPATCH_LOG_FILE}"
  verification_run_protocol_probes
}

verification_scenario_fresh_install_vless_plain() {
  printf 'SCENARIO=fresh_install_vless_plain\n'
  printf '%s\n' "${VERIFY_CURRENT_SCENARIO}" >> "${REMOTE_DISPATCH_LOG_FILE}"
  verification_run_protocol_probes
}
WRAP_EOF
awk -v wrapper_file="${PAYLOAD_FILE}.wrapper" '
  $0 == "if ! mkdir \"${LOCK_DIR}\" 2>/dev/null; then" {
    while ((getline line < wrapper_file) > 0) {
      print line
    }
    close(wrapper_file)
  }
  { print }
' "${PAYLOAD_FILE}" > "${PAYLOAD_FILE}.tmp"
mv "${PAYLOAD_FILE}.tmp" "${PAYLOAD_FILE}"
perl -0pi -e 's|state_file=/root/.sing-box-vps/runtime/protocols/vless-reality.env|state_file='"${STATE_FILE}"'|g' "${PAYLOAD_FILE}"
perl -0pi -e 's|state_file=/root/.sing-box-vps/runtime/protocols/anytls.env|state_file='"${ANYTLS_STATE_FILE}"'|g' "${PAYLOAD_FILE}"
perl -0pi -e 's|state_file=/root/.sing-box-vps/runtime/protocols/http.env|state_file='"${HTTP_STATE_FILE}"'|g' "${PAYLOAD_FILE}"
perl -0pi -e 's|store_file=/root/.sing-box-vps/runtime/protocols/instances/http.json|store_file='"${HTTP_STORE_FILE}"'|g' "${PAYLOAD_FILE}"
perl -0pi -e 's|state_file=/root/.sing-box-vps/runtime/protocols/shadowsocks.env|state_file='"${SHADOWSOCKS_STATE_FILE}"'|g' "${PAYLOAD_FILE}"
perl -0pi -e 's|store_file=/root/.sing-box-vps/runtime/protocols/instances/shadowsocks.json|store_file='"${SHADOWSOCKS_STORE_FILE}"'|g' "${PAYLOAD_FILE}"
perl -0pi -e 's|state_file=/root/.sing-box-vps/runtime/protocols/trojan.env|state_file='"${TROJAN_STATE_FILE}"'|g' "${PAYLOAD_FILE}"
perl -0pi -e 's|store_file=/root/.sing-box-vps/runtime/protocols/instances/trojan.json|store_file='"${TROJAN_STORE_FILE}"'|g' "${PAYLOAD_FILE}"

# The fake payload must not touch host TUN/bridge or endpoint resources.
CALLS_FILE="${CALLS_FILE}" \
CONFIG_PRESENT_FILE="${CONFIG_PRESENT_FILE}" \
PORT_FILE="${PORT_FILE}" \
UUID_FILE="${UUID_FILE}" \
SNI_FILE="${SNI_FILE}" \
CONFIG_FILE="${CONFIG_FILE}" \
VERIFY_LEGACY_CONFIG_FILE="${CONFIG_FILE}" \
VERIFY_LEGACY_KEY_FILE="${LEGACY_KEY_FILE}" \
VERIFY_LEGACY_SERVICE_FILE="${LEGACY_SERVICE_FILE}" \
PROTOCOLS_DIR="${PROTOCOLS_DIR}" \
SERVICE_FILE_PRESENT_FILE="${SERVICE_FILE_PRESENT_FILE}" \
SBV_PRESENT_FILE="${SBV_PRESENT_FILE}" \
SERVICE_ACTIVE_FILE="${SERVICE_ACTIVE_FILE}" \
STATE_FILE="${STATE_FILE}" \
INSTANCE_STATE_FILE="${INSTANCE_STATE_FILE}" \
ANYTLS_STATE_FILE="${ANYTLS_STATE_FILE}" \
SOCKS_STATE_FILE="${SOCKS_STATE_FILE}" \
SOCKS_STORE_FILE="${SOCKS_STORE_FILE}" \
HTTP_STATE_FILE="${HTTP_STATE_FILE}" \
HTTP_STORE_FILE="${HTTP_STORE_FILE}" \
SHADOWSOCKS_STATE_FILE="${SHADOWSOCKS_STATE_FILE}" \
SHADOWSOCKS_STORE_FILE="${SHADOWSOCKS_STORE_FILE}" \
TROJAN_STATE_FILE="${TROJAN_STATE_FILE}" \
TROJAN_STORE_FILE="${TROJAN_STORE_FILE}" \
INDEX_FILE="${INDEX_FILE}" \
ASSERT_LOG_FILE="${ASSERT_LOG_FILE}" \
REMOTE_DISPATCH_LOG_FILE="${REMOTE_DISPATCH_LOG_FILE}" \
INSTALL_COUNT_FILE="${INSTALL_COUNT_FILE}" \
PROBE_CLIENT_PID_FILE="${TMP_DIR}/probe-client.pid" \
PROBE_HTTP_PID_FILE="${TMP_DIR}/probe-http.pid" \
VERIFY_REMOTE_INSTALL_SCRIPT="${EMBEDDED_INSTALL_SCRIPT}" \
VERIFY_REMOTE_UNINSTALL_SCRIPT="${EMBEDDED_UNINSTALL_SCRIPT}" \
REAL_JQ="${REAL_JQ}" \
VERIFY_REMOTE_SKIP_PRIVILEGED_RESOURCES=1 \
PATH="${TMP_DIR}:/usr/local/bin:/usr/bin:/bin" bash "${PAYLOAD_FILE}" \
    fresh_install_vless \
    reconfigure_existing_install \
    legacy_takeover_export \
    fresh_install_anytls \
    fresh_install_socks \
    fresh_install_http \
    fresh_install_shadowsocks \
    fresh_install_trojan \
    fresh_install_vmess \
    fresh_install_vless_plain \
    runtime_smoke \
    uninstall_and_reinstall \
    > "${STDOUT_FILE}" \
    2> "${STDERR_FILE}" || {
      cat "${STDOUT_FILE}" >&2
      cat "${STDERR_FILE}" >&2
      exit 1
    }

grep -Fqx 'SCENARIO=fresh_install_vless' "${STDOUT_FILE}"
grep -Fqx 'SCENARIO=reconfigure_existing_install' "${STDOUT_FILE}"
grep -Fqx 'SCENARIO=legacy_takeover_export' "${STDOUT_FILE}"
grep -Fqx 'SCENARIO=fresh_install_anytls' "${STDOUT_FILE}"
grep -Fqx 'SCENARIO=fresh_install_socks' "${STDOUT_FILE}"
grep -Fqx 'SCENARIO=fresh_install_http' "${STDOUT_FILE}"
grep -Fqx 'SCENARIO=fresh_install_shadowsocks' "${STDOUT_FILE}"
grep -Fqx 'SCENARIO=fresh_install_trojan' "${STDOUT_FILE}"
grep -Fqx 'SCENARIO=fresh_install_vmess' "${STDOUT_FILE}"
grep -Fqx 'SCENARIO=fresh_install_vless_plain' "${STDOUT_FILE}"
grep -Fqx 'SCENARIO=uninstall_and_reinstall' "${STDOUT_FILE}"
grep -Fqx 'SCENARIO=runtime_smoke' "${STDOUT_FILE}"
grep -Fq '__SING_BOX_VPS_REMOTE_ARTIFACT_BUNDLE_BEGIN__' "${STDOUT_FILE}"
grep -Fq '__SING_BOX_VPS_REMOTE_ARTIFACT_BUNDLE_END__' "${STDOUT_FILE}"
mkdir -p "${ARTIFACT_DIR}"
awk '
  /__SING_BOX_VPS_REMOTE_ARTIFACT_BUNDLE_BEGIN__/ { capture=1; next }
  /__SING_BOX_VPS_REMOTE_ARTIFACT_BUNDLE_END__/ { capture=0; exit }
  capture { print }
' "${STDOUT_FILE}" | base64 -d | tar -xzf - -C "${ARTIFACT_DIR}"
[[ -f "${ARTIFACT_DIR}/meta/scenarios.txt" ]]
[[ -f "${ARTIFACT_DIR}/scenarios/fresh_install_vless/protocols/index.env" ]]
[[ -f "${ARTIFACT_DIR}/scenarios/fresh_install_vless/listeners.ss-lntp.txt" ]]
grep -Fqx 'sing-box version 1.14.11' "${ARTIFACT_DIR}/scenarios/fresh_install_vless/sing-box.version.txt"
[[ -f "${ARTIFACT_DIR}/scenarios/fresh_install_vless/wireguard-endpoint-system/result.env" ]]
grep -Fqx 'RESULT=blocked' \
  "${ARTIFACT_DIR}/scenarios/fresh_install_vless/wireguard-endpoint-system/result.env"
grep -Fqx 'REASON=privileged_resource_probe_disabled' \
  "${ARTIFACT_DIR}/scenarios/fresh_install_vless/wireguard-endpoint-system/result.env"
[[ -f "${ARTIFACT_DIR}/scenarios/fresh_install_vless/sbv-status.txt" ]]
grep -Fqx 'RESULT=success' "${ARTIFACT_DIR}/scenarios/fresh_install_vless/protocol-probes/vless-reality/result.env"
[[ -f "${ARTIFACT_DIR}/scenarios/reconfigure_existing_install/config.diff.txt" ]]
grep -Fqx 'RESULT=success' "${ARTIFACT_DIR}/scenarios/reconfigure_existing_install/protocol-probes/vless-reality/result.env"
jq -e '.ok and any(.nodes[]; .protocol == "vless-reality" and (.links.vless | startswith("vless://")))' \
  "${ARTIFACT_DIR}/scenarios/legacy_takeover_export/node-links.json" >/dev/null
jq -e '.inbounds[] | select(.type == "vless" and .tag == "legacy-vless-in") | .tls.enabled == true and .tls.reality.enabled == true and .tls.reality.handshake.server == "www.cloudflare.com" and .tls.reality.handshake.server_port == 443' \
  "${ARTIFACT_DIR}/scenarios/legacy_takeover_export/config.json" >/dev/null
grep -Fqx 'RESULT=success' "${ARTIFACT_DIR}/scenarios/legacy_takeover_export/protocol-probes/vless-reality/result.env"
jq -e '.outbounds[0] | has("flow") | not' \
  "${ARTIFACT_DIR}/scenarios/legacy_takeover_export/protocol-probes/vless-reality/client.json" >/dev/null
grep -Fqx 'RESULT=success' "${ARTIFACT_DIR}/scenarios/fresh_install_anytls/protocol-probes/anytls/result.env"
grep -Fqx 'sing-box version 1.14.11' "${ARTIFACT_DIR}/scenarios/fresh_install_anytls/sing-box.version.txt"
[[ -f "${ARTIFACT_DIR}/scenarios/fresh_install_socks/config.json" ]]
[[ -f "${ARTIFACT_DIR}/scenarios/fresh_install_socks/protocols/instances/socks.json" ]]
grep -Fqx 'RESULT=success' "${ARTIFACT_DIR}/scenarios/fresh_install_socks/protocol-probes/socks/result.env"
[[ -f "${ARTIFACT_DIR}/scenarios/fresh_install_http/config.json" ]]
[[ -f "${ARTIFACT_DIR}/scenarios/fresh_install_http/protocols/instances/http.json" ]]
"${REAL_JQ}" -e '.revision==3 and .instances[0].id=="main" and
  .instances[0].name=="Recreated HTTP"' \
  "${ARTIFACT_DIR}/scenarios/fresh_install_http/protocols/instances/http.json" >/dev/null
"${REAL_JQ}" -e '.ok==true and .revision==2' \
  "${ARTIFACT_DIR}/scenarios/fresh_install_http/empty-delete.json" >/dev/null
grep -Fq '当前已安装协议: 无' "${ARTIFACT_DIR}/scenarios/fresh_install_http/empty-cancel.txt"
grep -Fqx 'RESULT=success' "${ARTIFACT_DIR}/scenarios/fresh_install_http/protocol-probes/http/result.env"
[[ -f "${ARTIFACT_DIR}/scenarios/fresh_install_shadowsocks/config.json" ]]
[[ -f "${ARTIFACT_DIR}/scenarios/fresh_install_shadowsocks/protocols/instances/shadowsocks.json" ]]
grep -Fqx 'RESULT=success' "${ARTIFACT_DIR}/scenarios/fresh_install_shadowsocks/protocol-probes/shadowsocks/result.env"
[[ -f "${ARTIFACT_DIR}/scenarios/fresh_install_trojan/config.json" ]]
[[ -f "${ARTIFACT_DIR}/scenarios/fresh_install_trojan/protocols/instances/trojan.json" ]]
grep -Fqx 'RESULT=success' "${ARTIFACT_DIR}/scenarios/fresh_install_trojan/protocol-probes/trojan/result.env"
[[ -f "${ARTIFACT_DIR}/scenarios/runtime_smoke/sing-box-check.txt" ]]
grep -Fqx 'STATUS=success' "${ARTIFACT_DIR}/scenarios/runtime_smoke/result.env"
grep -Fqx 'RESULT=success' "${ARTIFACT_DIR}/scenarios/runtime_smoke/protocol-probes/shadowsocks/result.env"
grep -Fqx 'RESULT=success' "${ARTIFACT_DIR}/scenarios/uninstall_and_reinstall/protocol-probes/vless-reality/result.env"
[[ -f "${ARTIFACT_DIR}/scenarios/runtime_smoke/protocol-probes/shadowsocks/client.json" ]]
[[ -f "${ARTIFACT_DIR}/scenarios/runtime_smoke/protocol-probes/shadowsocks/probe.stdout.txt" ]]
grep -Fq 'verification_run_protocol_probes' "${PAYLOAD_FILE}"
grep -Fq 'verification_scenario_upgrade_1_13_to_1_14' "${PAYLOAD_FILE}"
grep -Fq 'run_verification_scenario upgrade_1_13_to_1_14 verification_scenario_upgrade_1_13_to_1_14' "${PAYLOAD_FILE}"
grep -Fq 'verification_scenario_multi_protocol_coexistence' "${PAYLOAD_FILE}"
grep -Fq 'verification_scenario_fresh_install_http' "${PAYLOAD_FILE}"
grep -Fq 'verification_scenario_fresh_install_shadowsocks' "${PAYLOAD_FILE}"
grep -Fq 'verification_scenario_fresh_install_trojan' "${PAYLOAD_FILE}"
grep -Fq 'verification_scenario_fresh_install_vmess' "${PAYLOAD_FILE}"
grep -Fq 'verification_scenario_fresh_install_vless_plain' "${PAYLOAD_FILE}"
grep -Fq 'verification_scenario_upgrade_rollback_1_13_to_1_14' "${PAYLOAD_FILE}"
! grep -Fq 'verification_execute_single_protocol_probe vless-reality /root/.sing-box-vps/runtime/config.json' "${PAYLOAD_FILE}"
grep -Fqx 'test:-f|/root/.sing-box-vps/runtime/protocols/vless-reality.env|' "${ASSERT_LOG_FILE}"
grep -Fqx 'test:-f|/root/.sing-box-vps/runtime/protocols/vless-reality.d/imported-1.env|' "${ASSERT_LOG_FILE}"
grep -Fqx 'test:-f|/root/.sing-box-vps/runtime/protocols/anytls.env|' "${ASSERT_LOG_FILE}"
grep -Fqx 'test:-f|/root/.sing-box-vps/runtime/protocols/index.env|' "${ASSERT_LOG_FILE}"
grep -Fqx 'grep:-Fqx CONFIG_SCHEMA_VERSION=2 /root/.sing-box-vps/runtime/protocols/vless-reality.env' "${ASSERT_LOG_FILE}"
grep -Fqx 'grep:-Fqx DEFAULT_INSTANCE_ID=imported-1 /root/.sing-box-vps/runtime/protocols/vless-reality.env' "${ASSERT_LOG_FILE}"
grep -Fqx 'grep:-Fqx INSTANCE_IDS=imported-1 /root/.sing-box-vps/runtime/protocols/vless-reality.env' "${ASSERT_LOG_FILE}"
grep -Fqx 'grep:-Fqx PORT=443 /root/.sing-box-vps/runtime/protocols/vless-reality.d/imported-1.env' "${ASSERT_LOG_FILE}"
grep -Fqx 'grep:-Fqx SNI=www.cloudflare.com /root/.sing-box-vps/runtime/protocols/vless-reality.d/imported-1.env' "${ASSERT_LOG_FILE}"
grep -Fqx 'grep:-Fq stale.example.com /root/.sing-box-vps/runtime/protocols/vless-reality.d/main.env' "${ASSERT_LOG_FILE}"
grep -Fqx 'jq:-r|.inbounds[0].users[0].uuid // empty|/root/.sing-box-vps/runtime/config.json' "${ASSERT_LOG_FILE}"
grep -Fqx 'jq:-r|.inbounds[0].tls.server_name // empty|/root/.sing-box-vps/runtime/config.json' "${ASSERT_LOG_FILE}"
grep -Fqx 'jq:-r|.inbounds[0].listen_port // empty|/root/.sing-box-vps/runtime/config.json' "${ASSERT_LOG_FILE}"
grep -Fqx 'grep:-Fqx PORT=8443 /root/.sing-box-vps/runtime/protocols/vless-reality.d/main.env' "${ASSERT_LOG_FILE}"
grep -Fqx 'grep:-Fqx UUID=22222222-2222-4222-8222-222222222222 /root/.sing-box-vps/runtime/protocols/vless-reality.d/main.env' "${ASSERT_LOG_FILE}"
grep -Fqx 'grep:-Fqx SNI=www.apple.com /root/.sing-box-vps/runtime/protocols/vless-reality.d/main.env' "${ASSERT_LOG_FILE}"
grep -Fqx "grep:-Fqx REALITY_PRIVATE_KEY=${VALID_REALITY_PRIVATE_KEY} /root/.sing-box-vps/runtime/protocols/vless-reality.env" "${ASSERT_LOG_FILE}"
grep -Fqx "grep:-Fqx REALITY_PUBLIC_KEY=${VALID_REALITY_PUBLIC_KEY} /root/.sing-box-vps/runtime/protocols/vless-reality.env" "${ASSERT_LOG_FILE}"
grep -Fqx 'grep:-Fqx PORT=9443 /root/.sing-box-vps/runtime/protocols/anytls.env' "${ASSERT_LOG_FILE}"
grep -Fqx 'grep:-Fqx DOMAIN=anytls.example.com /root/.sing-box-vps/runtime/protocols/anytls.env' "${ASSERT_LOG_FILE}"
grep -Fqx 'grep:-Fqx PASSWORD=anytls-pass /root/.sing-box-vps/runtime/protocols/anytls.env' "${ASSERT_LOG_FILE}"
grep -Fqx 'UUID=44444444-4444-4444-8444-444444444444' "${INSTANCE_STATE_FILE}"
grep -Fq "bash:${EMBEDDED_INSTALL_SCRIPT} " "${CALLS_FILE}"
grep -Fqx "bash:${EMBEDDED_INSTALL_SCRIPT} agent instance delete http --json --yes --expected-revision 1 --id main" "${CALLS_FILE}"
grep -Fq 'bash:/usr/local/bin/sbv ' "${CALLS_FILE}"
grep -Fqx "bash:${EMBEDDED_UNINSTALL_SCRIPT} --keep-config --purge" "${CALLS_FILE}"
grep -Fqx 'uninstall-confirm:n' "${CALLS_FILE}"
grep -Fqx 'uninstall-confirm:y' "${CALLS_FILE}"
! grep -Fq "bash:${EMBEDDED_UNINSTALL_SCRIPT} --yes" "${CALLS_FILE}"
! grep -Fq '/root/Clouds/sing-box-vps/install.sh' "${CALLS_FILE}"
! grep -Fq '/root/Clouds/sing-box-vps/uninstall.sh' "${CALLS_FILE}"
