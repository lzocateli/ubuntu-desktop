#!/usr/bin/env bats

setup() {
  REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"
  FIXTURE_HOME="${BATS_TEST_TMPDIR}/home com espaco"
  FIXTURE_BIN="${BATS_TEST_TMPDIR}/bin"
  CAPTURE="${BATS_TEST_TMPDIR}/calls"
  export FIXTURE_HOME FIXTURE_BIN CAPTURE
  mkdir -p "$FIXTURE_BIN" "$FIXTURE_HOME"
  cat >"$FIXTURE_BIN/uv" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
tools="$HOME/.local/share/uv/tools"
bin="$HOME/.local/bin"
case "$*" in
  'tool dir') printf '%s\n' "$tools" ;;
  'tool dir --bin') printf '%s\n' "$bin" ;;
  'tool install --force '*)
    printf 'install %s %s\n' "$4" "$6" >>"$CAPTURE"
    name="${4%%==*}" version="${4##*==}" core="${6##*==}"
    mkdir -p "$tools/$name/bin" "$bin"
    printf '#!/usr/bin/env bash\necho %s %s\n' "$version" "$core" >"$tools/$name/bin/python"
    printf '#!/usr/bin/env bash\necho %s\n' "$version" >"$bin/$name"
    chmod +x "$tools/$name/bin/python" "$bin/$name"
    ;;
  *) exit 98 ;;
esac
STUB
  cat >"$FIXTURE_BIN/pwsh" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
script="${!#}"
module="$(sed -E "s/.*(ModuleName|-Name) = ?'([^']+)'.*/\2/; s/.*-Name '([^']+)'.*/\1/" <<<"$script")"
state="$HOME/.local/share/powershell/Modules/$module"
if [[ "$script" == *Install-PSResource* ]]; then
  printf 'install-module %s\n' "$module" >>"$CAPTURE"
  [[ "$script" == *'-Scope CurrentUser'* ]] || exit 97
  mkdir -p "$state"
elif [[ -d "$state" ]]; then
  echo present
else
  echo absent
fi
STUB
  chmod +x "$FIXTURE_BIN/uv" "$FIXTURE_BIN/pwsh"
  export PATH="$FIXTURE_BIN:$PATH"
  export ANSIBLE_ROLES_PATH="$REPO_ROOT/ansible/roles"
}

@test "instala ferramentas fixadas no escopo do usuario e reaplicacao converge" {
  run ansible-playbook -i localhost, "$REPO_ROOT/tests/ansible/terminal-project-tools.yml"
  [ "$status" -eq 0 ]
  grep -Fx 'install ansible-lint==26.11.1 ansible-core==2.22.1' "$CAPTURE"
  grep -Fx 'install molecule==26.12.0 ansible-core==2.22.1' "$CAPTURE"
  grep -Fx 'install-module Pester' "$CAPTURE"
  grep -Fx 'install-module PSScriptAnalyzer' "$CAPTURE"
  run ansible-playbook -i localhost, "$REPO_ROOT/tests/ansible/terminal-project-tools.yml"
  [ "$status" -eq 0 ]
  [[ "$output" == *'changed=0'* ]]
  [ "$(wc -l <"$CAPTURE")" -eq 4 ]
}

@test "versao divergente do ansible-core dispara reinstalacao somente da ferramenta afetada" {
  run ansible-playbook -i localhost, "$REPO_ROOT/tests/ansible/terminal-project-tools.yml"
  [ "$status" -eq 0 ]
  printf '#!/usr/bin/env bash\necho 26.11.1 2.20.1\n' \
    >"$FIXTURE_HOME/.local/share/uv/tools/ansible-lint/bin/python"
  : >"$CAPTURE"
  run ansible-playbook -i localhost, "$REPO_ROOT/tests/ansible/terminal-project-tools.yml"
  [ "$status" -eq 0 ]
  [ "$(cat "$CAPTURE")" = 'install ansible-lint==26.11.1 ansible-core==2.22.1' ]
}

@test "check mode nao instala ferramentas nem altera a fixture" {
  before="$(find "$FIXTURE_HOME" -printf '%P %m %s\n' | sort)"
  run ansible-playbook -i localhost, "$REPO_ROOT/tests/ansible/terminal-project-tools.yml" --check --diff
  [ "$status" -eq 0 ]
  [[ "$output" == *'seria instalado'* ]]
  [ ! -e "$CAPTURE" ]
  [ "$(find "$FIXTURE_HOME" -printf '%P %m %s\n' | sort)" = "$before" ]
}

@test "ansible-core das ferramentas acompanha a versao padrao do bootstrap" {
  bootstrap="$(sed -nE 's/^readonly DEFAULT_ANSIBLE_VERSION="([^"]+)"$/\1/p' "$REPO_ROOT/scripts/bash/bootstrap-ansible.sh")"
  role="$(sed -nE 's/^terminal_project_tools_ansible_core_version: (.+)$/\1/p' "$REPO_ROOT/ansible/roles/terminal/defaults/main.yml")"
  [ -n "$bootstrap" ]
  [ "$bootstrap" = "$role" ]
}
