#!/usr/bin/env bats
# shellcheck disable=SC2088 # ~ literal e intencional: o helper remoto o expande

render() {
  ansible localhost --connection local \
    --module-name ansible.builtin.template \
    --args "src='$1' dest='$2' mode=0700" \
    --extra-vars "@${VARS_FILE}" >/dev/null
}

setup() {
  REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"
  TEMPLATES="${REPO_ROOT}/ansible/roles/terminal/templates"
  HOME="${BATS_TEST_TMPDIR}/home remoto"
  BIN_DIR="${HOME}/.local/bin"
  STUB_DIR="${BATS_TEST_TMPDIR}/stubs"
  CAPTURE="${BATS_TEST_TMPDIR}/captura.txt"
  PROJECTS="${HOME}/projetos"
  VARS_FILE="${BATS_TEST_TMPDIR}/vars.json"
  export HOME CAPTURE
  unset TMUX
  mkdir -p "${BIN_DIR}" "${STUB_DIR}" "${PROJECTS}/meu projeto" "${PROJECTS}/api"

  cat >"${VARS_FILE}" <<EOF
{"terminal_claude_bin": "${BIN_DIR}/claude",
 "terminal_claude_default_dir": "${PROJECTS}",
 "terminal_claude_remote_ssh_alias": "tux-lab",
 "terminal_claude_remote_helper": ".local/bin/claude-tmux"}
EOF
  render "${TEMPLATES}/claude-tmux.sh.j2" "${BIN_DIR}/claude-tmux"
  render "${TEMPLATES}/claude-lab.sh.j2" "${BATS_TEST_TMPDIR}/claude-lab"
  printf '#!/usr/bin/env bash\nexit 0\n' >"${BIN_DIR}/claude"
  chmod 0700 "${BIN_DIR}/claude"

  cat >"${STUB_DIR}/tmux" <<'EOF'
#!/usr/bin/env bash
if [[ "${1:-}" == has-session ]]; then
  [[ "${TMUX_TEST_SESSION_EXISTS:-false}" == true ]]
  exit
fi
{ printf 'cwd=%s\n' "${PWD}"; printf '%s\n' "$@"; } >"${CAPTURE}"
EOF
  cat >"${STUB_DIR}/ssh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" >"${CAPTURE}"
EOF
  chmod 0700 "${STUB_DIR}/tmux" "${STUB_DIR}/ssh"
  PATH="${STUB_DIR}:${PATH}"
}

@test "claude-tmux cria sessao na pasta padrao com nome derivado e sem argumentos extras" {
  run "${BIN_DIR}/claude-tmux"
  [ "${status}" -eq 0 ]
  grep -Fx -- "cwd=${PROJECTS}" "${CAPTURE}"
  grep -Fx -- new-session "${CAPTURE}"
  grep -Fx -- claude-projetos "${CAPTURE}"
  grep -Fx -- "exec $(printf '%q' "${BIN_DIR}/claude")" "${CAPTURE}"
}

@test "claude-tmux repassa --continue e aceita pasta relativa com espacos" {
  run "${BIN_DIR}/claude-tmux" -d 'meu projeto' -- --continue
  [ "${status}" -eq 0 ]
  grep -Fx -- "cwd=${PROJECTS}/meu projeto" "${CAPTURE}"
  grep -Fx -- claude-meu-projeto "${CAPTURE}"
  [ "$(tail -n 2 "${CAPTURE}" | tr '\n' ' ')" = "${BIN_DIR}/claude --continue " ]
}

@test "claude-tmux expande ~/ e usa sessao informada" {
  run "${BIN_DIR}/claude-tmux" -d '~/projetos/api' -s api-b -- --resume
  [ "${status}" -eq 0 ]
  grep -Fx -- "cwd=${PROJECTS}/api" "${CAPTURE}"
  grep -Fx -- api-b "${CAPTURE}"
  grep -Fx -- --resume "${CAPTURE}"
}

@test "claude-tmux reconecta sessao existente e avisa que ignora argumentos" {
  run env TMUX_TEST_SESSION_EXISTS=true "${BIN_DIR}/claude-tmux" -d api -- --resume
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"ja existe"* ]]
  grep -Fx -- attach-session "${CAPTURE}"
  grep -Fx -- =claude-api "${CAPTURE}"
  run grep -Fx -- --resume "${CAPTURE}"
  [ "${status}" -ne 0 ]
}

@test "claude-tmux dry-run mostra o comando sem chamar tmux new-session" {
  run "${BIN_DIR}/claude-tmux" --dry-run -d api -- --continue
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"tmux new-session -s claude-api"* ]]
  [ ! -e "${CAPTURE}" ]
}

@test "claude-tmux recusa entradas invalidas com codigo 2" {
  run "${BIN_DIR}/claude-tmux" --bogus
  [ "${status}" -eq 2 ]
  run "${BIN_DIR}/claude-tmux" -s 'a.b'
  [ "${status}" -eq 2 ]
  run "${BIN_DIR}/claude-tmux" -d
  [ "${status}" -eq 2 ]
  run "${BIN_DIR}/claude-tmux" -d inexistente
  [ "${status}" -eq 1 ]
}

@test "claude-tmux aceita -c e -r como atalhos de --continue e --resume" {
  run "${BIN_DIR}/claude-tmux" -d api -c
  [ "${status}" -eq 0 ]
  [ "$(tail -n 2 "${CAPTURE}" | tr '\n' ' ')" = "${BIN_DIR}/claude --continue " ]

  run "${BIN_DIR}/claude-tmux" -r -d api -- --model example
  [ "${status}" -eq 0 ]
  [ "$(tail -n 4 "${CAPTURE}" | tr '\n' ' ')" = "${BIN_DIR}/claude --resume --model example " ]
}

@test "claude-tmux -r ID retoma a conversa informada" {
  run "${BIN_DIR}/claude-tmux" -d api -r 8a0c153d-2c39-48bb-b3af-04767245452e
  [ "${status}" -eq 0 ]
  [ "$(tail -n 3 "${CAPTURE}" | tr '\n' ' ')" = "${BIN_DIR}/claude --resume 8a0c153d-2c39-48bb-b3af-04767245452e " ]
}

@test "claude-tmux -n cria a pasta dentro de projetos e abre o claude nela" {
  run "${BIN_DIR}/claude-tmux" -n "projeto novo"
  [ "${status}" -eq 0 ]
  [ -d "${PROJECTS}/projeto novo" ]
  [[ "${output}" == *"pasta criada: ${PROJECTS}/projeto novo"* ]]
  grep -Fx -- "cwd=${PROJECTS}/projeto novo" "${CAPTURE}"
  grep -Fx -- claude-projeto-novo "${CAPTURE}"

  run "${BIN_DIR}/claude-tmux" -n api -c
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"a pasta ja existe; abrindo: ${PROJECTS}/api"* ]]
  [ "$(tail -n 2 "${CAPTURE}" | tr '\n' ' ')" = "${BIN_DIR}/claude --continue " ]
}

@test "claude-tmux -n recusa caminho fora de projetos, com .. ou junto com -d" {
  for path in ../fora /tmp/fora 'api/../fora' '~/fora'; do
    run "${BIN_DIR}/claude-tmux" -n "${path}"
    [ "${status}" -eq 2 ]
  done
  [ ! -e "${HOME}/fora" ]
  [ ! -e "${PROJECTS}/../fora" ]

  run "${BIN_DIR}/claude-tmux" -d api -n outro
  [ "${status}" -eq 2 ]
  [ ! -e "${PROJECTS}/outro" ]

  touch "${PROJECTS}/arquivo"
  run "${BIN_DIR}/claude-tmux" -n arquivo
  [ "${status}" -eq 1 ]
}

@test "claude-tmux -n em dry-run mostra mkdir sem criar a pasta" {
  run "${BIN_DIR}/claude-tmux" --dry-run -n simulado
  [ "${status}" -eq 0 ]
  [ ! -e "${PROJECTS}/simulado" ]
  [[ "${output}" == *"$(printf '%q ' mkdir -p -- "${PROJECTS}/simulado")"* ]]
  [[ "${output}" == *"new-session -s claude-simulado -c $(printf '%q' "${PROJECTS}/simulado")"* ]]
}

@test "claude-tmux sem -n recusa pasta inexistente e sugere -n" {
  run "${BIN_DIR}/claude-tmux" -d nao-existe
  [ "${status}" -eq 1 ]
  [[ "${output}" == *"use -n para criar"* ]]
}

@test "claude-tmux --help sai com zero sem criar log" {
  run "${BIN_DIR}/claude-tmux" --help
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"Uso: claude-tmux"* ]]
  [ ! -d "${HOME}/.local/share/ubuntu-desktop" ]
}

@test "claude-lab conecta com ssh -t e traduz HOME local, -c e -r" {
  run "${BATS_TEST_TMPDIR}/claude-lab" -d "${HOME}/projetos/meu projeto" -c
  [ "${status}" -eq 0 ]
  [ "$(sed -n 1,2p "${CAPTURE}" | tr '\n' ' ')" = "-t tux-lab " ]
  expected="$(printf '%q ' .local/bin/claude-tmux -d '~/projetos/meu projeto' -- --continue)"
  [ "$(sed -n 3p "${CAPTURE}")" = "${expected% }" ]

  run "${BATS_TEST_TMPDIR}/claude-lab" -r -s api-b -- --model example
  [ "${status}" -eq 0 ]
  expected="$(printf '%q ' .local/bin/claude-tmux -s api-b -- --resume --model example)"
  [ "$(sed -n 3p "${CAPTURE}")" = "${expected% }" ]
}

@test "claude-lab -r ID repassa o id da conversa" {
  run "${BATS_TEST_TMPDIR}/claude-lab" -d api -r 8a0c153d-2c39-48bb-b3af-04767245452e
  [ "${status}" -eq 0 ]
  expected="$(printf '%q ' .local/bin/claude-tmux -d api -- --resume 8a0c153d-2c39-48bb-b3af-04767245452e)"
  [ "$(sed -n 3p "${CAPTURE}")" = "${expected% }" ]
}

@test "claude-lab -n repassa a pasta nova traduzindo o HOME local" {
  run "${BATS_TEST_TMPDIR}/claude-lab" -n "${HOME}/projetos/meu projeto"
  [ "${status}" -eq 0 ]
  expected="$(printf '%q ' .local/bin/claude-tmux -n '~/projetos/meu projeto')"
  [ "$(sed -n 3p "${CAPTURE}")" = "${expected% }" ]

  run "${BATS_TEST_TMPDIR}/claude-lab" -n novo
  [ "${status}" -eq 0 ]
  expected="$(printf '%q ' .local/bin/claude-tmux -n novo)"
  [ "$(sed -n 3p "${CAPTURE}")" = "${expected% }" ]
}

@test "claude-lab dry-run e help nao conectam" {
  run "${BATS_TEST_TMPDIR}/claude-lab" --dry-run -l
  [ "${status}" -eq 0 ]
  [[ "${output}" == "ssh -t tux-lab "* ]]
  [[ "${output}" == *"--list"* ]]
  run "${BATS_TEST_TMPDIR}/claude-lab" -h
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"Uso: claude-lab"* ]]
  [ ! -e "${CAPTURE}" ]
  run "${BATS_TEST_TMPDIR}/claude-lab" --bogus
  [ "${status}" -eq 2 ]
}
