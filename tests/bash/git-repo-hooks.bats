#!/usr/bin/env bats

setup() {
  REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"
  SCRIPT="${REPO_ROOT}/ansible/roles/git_config/files/git-enable-repo-hooks.sh"
  ROOT="${BATS_TEST_TMPDIR}/projetos com espaco"
  mkdir -p "${ROOT}"
  make_repo com-hooks hooks
  make_repo sem-hooks
  make_repo ja-ligado hooks
  git -C "${ROOT}/ja-ligado" config core.hooksPath .githooks
  make_repo outro-path hooks
  git -C "${ROOT}/outro-path" config core.hooksPath .husky
  mkdir -p "${ROOT}/nao-git/.githooks"
}

make_repo() {
  git init --quiet "${ROOT}/$1"
  if [[ "${2:-}" == hooks ]]; then
    mkdir -p "${ROOT}/$1/.githooks"
    printf '#!/bin/sh\nexit 0\n' >"${ROOT}/$1/.githooks/pre-commit"
    chmod +x "${ROOT}/$1/.githooks/pre-commit"
  fi
}

hooks_path() {
  git -C "${ROOT}/$1" config --local --get core.hooksPath || true
}

@test "liga so os repositorios com .githooks e preserva outro hooksPath" {
  run bash "${SCRIPT}" --root "${ROOT}"
  [ "$status" -eq 0 ]
  [ "$(hooks_path com-hooks)" = .githooks ]
  [ "$(hooks_path ja-ligado)" = .githooks ]
  [ "$(hooks_path outro-path)" = .husky ]
  [ -z "$(hooks_path sem-hooks)" ]
  [[ "$output" == *"ligados=1 ja=1 outro=1 sem-hooks=1 nao-exec=0"* ]]
}

@test "segunda execucao nao muda nada" {
  bash "${SCRIPT}" --root "${ROOT}" >/dev/null
  run bash "${SCRIPT}" --root "${ROOT}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"ligados=0 ja=2 outro=1 sem-hooks=1 nao-exec=0"* ]]
}

@test "dry-run relata sem gravar" {
  run bash "${SCRIPT}" --root "${ROOT}" --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" == *"ligaria"*"com-hooks"* ]]
  [ -z "$(hooks_path com-hooks)" ]
}

@test "uso invalido e pasta inexistente saem com 2" {
  run bash "${SCRIPT}" --root
  [ "$status" -eq 2 ]
  run bash "${SCRIPT}" --root "${ROOT}/nao-existe"
  [ "$status" -eq 2 ]
  run bash "${SCRIPT}" --nada
  [ "$status" -eq 2 ]
}

@test "ajuda nao altera nada" {
  run bash "${SCRIPT}" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"core.hooksPath=.githooks"* ]]
}

@test "role instala o comando, liga os hooks e e idempotente; check mode nao grava" {
  TEST_HOME="${BATS_TEST_TMPDIR}/home"
  mkdir -p "${TEST_HOME}"
  mv "${ROOT}" "${TEST_HOME}/projetos"
  export TEST_HOME TEST_USER="$(id -un)" TEST_GROUP="$(id -gn)"
  export GIT_ROLE_PATH="${REPO_ROOT}/ansible/roles/git_config"
  export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="${TEST_HOME}/.gitconfig"
  cat >"${BATS_TEST_TMPDIR}/play.yml" <<'YAML'
---
- name: Testar hooks dos repositorios em perfil descartavel
  hosts: localhost
  connection: local
  gather_facts: false
  vars:
    ubuntu_desktop_user: "{{ lookup('env', 'TEST_USER') }}"
    ubuntu_desktop_home: "{{ lookup('env', 'TEST_HOME') }}"
    git_config_group: "{{ lookup('env', 'TEST_GROUP') }}"
  tasks:
    - ansible.builtin.include_role:
        name: "{{ lookup('env', 'GIT_ROLE_PATH') }}"
YAML
  run ansible-playbook -i localhost, --limit localhost "${BATS_TEST_TMPDIR}/play.yml" --check
  [ "$status" -eq 0 ]
  [ -z "$(git -C "${TEST_HOME}/projetos/com-hooks" config --local --get core.hooksPath || true)" ]

  run ansible-playbook -i localhost, --limit localhost "${BATS_TEST_TMPDIR}/play.yml"
  [ "$status" -eq 0 ]
  [ -x "${TEST_HOME}/.local/bin/git-enable-repo-hooks" ]
  [ "$(git -C "${TEST_HOME}/projetos/com-hooks" config --local --get core.hooksPath)" = .githooks ]
  [ "$(git -C "${TEST_HOME}/projetos/outro-path" config --local --get core.hooksPath)" = .husky ]

  run ansible-playbook -i localhost, --limit localhost "${BATS_TEST_TMPDIR}/play.yml"
  [ "$status" -eq 0 ]
  [[ "$output" == *"changed=0"* ]]
}

@test "avisa hook sem permissao de execucao" {
  chmod -x "${ROOT}/com-hooks/.githooks/pre-commit"
  run bash "${SCRIPT}" --root "${ROOT}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"AVISO"*"com-hooks/.githooks/pre-commit nao e executavel"* ]]
  [[ "$output" == *"nao-exec=1"* ]]
}
