#!/usr/bin/env bats

setup() {
  REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"
  BOOTSTRAP="${REPO_ROOT}/scripts/bash/bootstrap-ansible.sh"
  WRAPPER="${REPO_ROOT}/scripts/bash/run-ansible.sh"
  INVENTORY="${REPO_ROOT}/ansible/inventories/example/hosts.yml"
  HOME="${BATS_TEST_TMPDIR}/home"
  export HOME
  mkdir -p "${HOME}"
}

setup_bootstrap_fixture() {
  BOOTSTRAP_FIXTURE="${BATS_TEST_TMPDIR}/controller com espacos"
  BOOTSTRAP_STUB_PATH="${BATS_TEST_TMPDIR}/bootstrap-bin:${PATH}"
  export BOOTSTRAP_MOCK_CALLS="${BATS_TEST_TMPDIR}/bootstrap-calls"
  export BOOTSTRAP_MOCK_TOOL_DIR="${BATS_TEST_TMPDIR}/uv tools"
  local stub_dir="${BATS_TEST_TMPDIR}/bootstrap-bin"
  mkdir -p "${BOOTSTRAP_FIXTURE}/scripts/bash" "${BOOTSTRAP_FIXTURE}/ansible" \
    "${stub_dir}" "${BOOTSTRAP_MOCK_TOOL_DIR}/ansible-core/bin"
  cp "${BOOTSTRAP}" "${BOOTSTRAP_FIXTURE}/scripts/bash/bootstrap-ansible.sh"
  cp "${REPO_ROOT}/ansible/requirements.yml" "${BOOTSTRAP_FIXTURE}/ansible/requirements.yml"
  BOOTSTRAP="${BOOTSTRAP_FIXTURE}/scripts/bash/bootstrap-ansible.sh"

  cat >"${stub_dir}/uname" <<'EOF'
#!/usr/bin/env bash
case "$1" in
  -s) printf '%s\n' Linux ;;
  -m) printf '%s\n' x86_64 ;;
  *) exit 1 ;;
esac
EOF
  cat >"${stub_dir}/uv" <<'EOF'
#!/usr/bin/env bash
printf 'uv %s\n' "$*" >>"${BOOTSTRAP_MOCK_CALLS}"
case "$*" in
  --version) printf '%s\n' 'uv 0.8.22' ;;
  'tool dir') printf '%s\n' "${BOOTSTRAP_MOCK_TOOL_DIR}" ;;
  'tool install --force '*) ;;
  *) exit 1 ;;
esac
EOF
  cat >"${stub_dir}/ansible-galaxy" <<'EOF'
#!/usr/bin/env bash
printf 'ansible-galaxy %s\n' "$*" >>"${BOOTSTRAP_MOCK_CALLS}"
case "$*" in
  'collection install --requirements-file '*) ;;
  'collection list community.general') printf '%s\n' 'community.general 11.3.0' ;;
  'collection list ansible.posix') printf 'ansible.posix %s\n' "${MOCK_POSIX_VERSION:-2.1.0}" ;;
  *) exit 1 ;;
esac
EOF
  cat >"${stub_dir}/ansible-playbook" <<'EOF'
#!/usr/bin/env bash
printf 'ansible-playbook %s\n' "$*" >>"${BOOTSTRAP_MOCK_CALLS}"
[[ "$*" == --version ]] || exit 1
printf '%s\n' 'ansible-playbook [core 2.22.1]'
EOF
  cat >"${BOOTSTRAP_MOCK_TOOL_DIR}/ansible-core/bin/python" <<'EOF'
#!/usr/bin/env bash
printf 'python %s\n' "$*" >>"${BOOTSTRAP_MOCK_CALLS}"
case "${2:-}" in
  *cryptography*) printf '%s\n' "${MOCK_CRYPTOGRAPHY_VERSION:-50.0.0}" ;;
  *winrm*) printf '%s\n' '0.5.0' ;;
  *) exit 1 ;;
esac
EOF
  for command in curl tar install mktemp; do
    cat >"${stub_dir}/${command}" <<'EOF'
#!/usr/bin/env bash
printf '%s %s\n' "$0" "$*" >>"${BOOTSTRAP_MOCK_CALLS}"
exit 1
EOF
  done
  chmod +x "${stub_dir}/"* "${BOOTSTRAP_MOCK_TOOL_DIR}/ansible-core/bin/python"
}

@test "bootstrap exibe ajuda sem criar artifacts" {
  setup_bootstrap_fixture

  for option in --help -help -h; do
    run env PATH="${BOOTSTRAP_STUB_PATH}" bash "${BOOTSTRAP}" "${option}"
    [ "${status}" -eq 0 ]
    [[ "${output}" == *"Uso: bootstrap-ansible.sh"* ]]
    [[ "${output}" == *"--cryptography-version VERSAO"* ]]
    [[ "${output}" == *"padrao: 50.0.0"* ]]
  done
  [ ! -e "${BOOTSTRAP_FIXTURE}/artifacts" ]
  [ ! -e "${BOOTSTRAP_MOCK_CALLS}" ]
}

@test "bootstrap valida cryptography e as duas collections" {
  setup_bootstrap_fixture

  run env PATH="${BOOTSTRAP_STUB_PATH}" MOCK_CRYPTOGRAPHY_VERSION=49.0.0 \
    bash "${BOOTSTRAP}" --cryptography-version 49.0.0

  [ "${status}" -eq 0 ]
  [[ "${output}" == *"community.general 11.3.0"* ]]
  [[ "${output}" == *"ansible.posix 2.1.0"* ]]
  [[ "${output}" == *"cryptography 49.0.0"* ]]
  grep -F -- "uv tool install --force ansible-core==2.22.1 --with cryptography==49.0.0 --with pywinrm==0.5.0" "${BOOTSTRAP_MOCK_CALLS}"
  grep -F -- "ansible-galaxy collection list community.general" "${BOOTSTRAP_MOCK_CALLS}"
  grep -F -- "ansible-galaxy collection list ansible.posix" "${BOOTSTRAP_MOCK_CALLS}"
}

@test "bootstrap rejeita versoes divergentes de ansible.posix e cryptography" {
  setup_bootstrap_fixture

  run env PATH="${BOOTSTRAP_STUB_PATH}" MOCK_POSIX_VERSION=2.0.0 bash "${BOOTSTRAP}"
  [ "${status}" -ne 0 ]
  [[ "${output}" == *"ansible.posix esperado 2.1.0; encontrado: 2.0.0"* ]]

  run env PATH="${BOOTSTRAP_STUB_PATH}" MOCK_CRYPTOGRAPHY_VERSION=51.0.0 bash "${BOOTSTRAP}"
  [ "${status}" -ne 0 ]
  [[ "${output}" == *"cryptography esperado 50.0.0; encontrado: 51.0.0"* ]]
}

@test "bootstrap simulado nao executa mutadores nem altera a fixture" {
  setup_bootstrap_fixture
  before="$(cd "${BOOTSTRAP_FIXTURE}" && find . -type f ! -path './artifacts/logs/*' -exec sha256sum {} + | sort)"

  for option in --dry-run -dryrun; do
    : >"${BOOTSTRAP_MOCK_CALLS}"
    run env PATH="${BOOTSTRAP_STUB_PATH}" bash "${BOOTSTRAP}" "${option}" --verbose
    [ "${status}" -eq 0 ]
    [[ "${output}" == *"simulacao concluida; nenhuma ferramenta foi instalada"* ]]
    [ "$(cat "${BOOTSTRAP_MOCK_CALLS}")" = 'uv --version' ]
    [ ! -e "${HOME}/.local" ]
  done
  after="$(cd "${BOOTSTRAP_FIXTURE}" && find . -type f ! -path './artifacts/logs/*' -exec sha256sum {} + | sort)"
  [ "${before}" = "${after}" ]
}

@test "wrapper exige inventario e limit" {
  run bash "${WRAPPER}" --inventory "${INVENTORY}"

  [ "${status}" -eq 2 ]
  [[ "${output}" == *"--limit e obrigatorio"* ]]
}

@test "wrapper propaga check diff limit e verbose" {
  stub_dir="${BATS_TEST_TMPDIR}/bin"
  capture="${BATS_TEST_TMPDIR}/arguments.txt"
  mkdir -p "${stub_dir}"
  cat >"${stub_dir}/ansible-playbook" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$@" >"${capture}"
EOF
  chmod +x "${stub_dir}/ansible-playbook"

  run env PATH="${stub_dir}:${PATH}" bash "${WRAPPER}" \
    --inventory "${INVENTORY}" --limit workstation01 --dry-run --verbose

  [ "${status}" -eq 0 ]
  grep -Fx -- "--check" "${capture}"
  grep -Fx -- "--diff" "${capture}"
  grep -Fx -- "--limit" "${capture}"
  grep -Fx -- "workstation01" "${capture}"
  grep -Fx -- "-v" "${capture}"
}

@test "wrapper bloqueia remocao real do Snap sem confirmacao" {
  run bash "${WRAPPER}" --inventory "${INVENTORY}" --limit workstation01 --remove-snap

  [ "${status}" -eq 2 ]
  [[ "${output}" == *"exige --confirm-remove-snap"* ]]
}

@test "wrapper bloqueia remocao real do dotnet legado sem confirmacao" {
  run bash "${WRAPPER}" --inventory "${INVENTORY}" --limit workstation01 --remove-legacy-dotnet

  [ "${status}" -eq 2 ]
  [[ "${output}" == *"exige --confirm-remove-legacy-dotnet"* ]]
}

@test "wrapper rejeita confirmacao dotnet sem pedido de remocao" {
  run bash "${WRAPPER}" --inventory "${INVENTORY}" --limit workstation01 --confirm-remove-legacy-dotnet

  [ "${status}" -eq 2 ]
  [[ "${output}" == *"exige --remove-legacy-dotnet"* ]]
}

@test "wrapper propaga migracao dotnet e check mode sem confirmar remocao real" {
  stub_dir="${BATS_TEST_TMPDIR}/bin"
  capture="${BATS_TEST_TMPDIR}/arguments.txt"
  mkdir -p "${stub_dir}"
  cat >"${stub_dir}/ansible-playbook" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$@" >"${capture}"
EOF
  chmod +x "${stub_dir}/ansible-playbook"

  run env PATH="${stub_dir}:${PATH}" bash "${WRAPPER}" \
    --inventory "${INVENTORY}" --limit workstation01 --tags dotnet,dotnet_env \
    --remove-legacy-dotnet --dry-run

  [ "${status}" -eq 0 ]
  grep -Fx -- '--check' "${capture}"
  grep -Fx -- '--diff' "${capture}"
  grep -Fx -- 'dotnet,dotnet_env,dotnet_migration' "${capture}"
  grep -Fx -- 'host_tools_remove_legacy_dotnet=true' "${capture}"
  grep -Fx -- 'host_tools_confirm_remove_legacy_dotnet=false' "${capture}"
}

@test "wrapper carrega Ansible Vault de diretorio externo sem expor senha" {
  stub_dir="${BATS_TEST_TMPDIR}/bin"
  capture="${BATS_TEST_TMPDIR}/arguments.txt"
  secrets_dir="${BATS_TEST_TMPDIR}/secrets"
  mkdir "${stub_dir}" "${secrets_dir}"
  chmod 700 "${secrets_dir}"
  printf '%s\n' '$ANSIBLE_VAULT;1.1;AES256' '64616461' >"${secrets_dir}/vault.yml"
  printf '%s\n' 'sentinel-secret' >"${secrets_dir}/vault-password"
  chmod 600 "${secrets_dir}/vault.yml" "${secrets_dir}/vault-password"
  cat >"${stub_dir}/ansible-playbook" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$@" >"${capture}"
EOF
  chmod +x "${stub_dir}/ansible-playbook"

  run env PATH="${stub_dir}:${PATH}" bash "${WRAPPER}" \
    --inventory "${INVENTORY}" --limit workstation01 \
    --secrets-dir "${secrets_dir}" --dry-run --verbose

  [ "${status}" -eq 0 ]
  grep -Fx -- "--extra-vars" "${capture}"
  grep -Fx -- "@${secrets_dir}/vault.yml" "${capture}"
  grep -Fx -- "--vault-password-file" "${capture}"
  grep -Fx -- "${secrets_dir}/vault-password" "${capture}"
  [[ "${output}" != *"sentinel-secret"* ]]
}
