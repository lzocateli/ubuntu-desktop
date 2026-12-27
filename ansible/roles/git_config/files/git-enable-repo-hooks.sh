#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf '%s\n' \
    'Uso: git-enable-repo-hooks [--root DIR] [--dry-run] [--help]' \
    'Liga core.hooksPath=.githooks em cada repositorio Git direto de DIR que tenha' \
    '.githooks/ (ex.: o pre-commit com Gitleaks). Padrao de DIR: ~/projetos.' \
    'Nao sobrescreve um core.hooksPath diferente ja configurado: so relata.' \
    'Nao usa core.hooksPath global, que quebraria repositorios sem .githooks.' \
    '--root DIR   Pasta com os clones (um nivel; nao desce em subpastas).' \
    '--dry-run    Mostra o que seria ligado, sem gravar.' \
    'Avisa hook sem permissao de execucao: o Git o ignora (corrija no repositorio com' \
    'git update-index --chmod=+x .githooks/<hook>).' \
    'Saida: uma linha por repositorio e o resumo "ligados=N ja=N outro=N sem-hooks=N nao-exec=N".' \
    'Codigos: 0 sucesso, 2 uso invalido. Rode de novo depois de clonar um repositorio.'
}

main() {
  local root="${HOME}/projetos" dry_run=false repo current
  local enabled=0 already=0 other=0 without=0 not_exec=0 hook
  while (($#)); do
    case "$1" in
      --root)
        (($# >= 2)) && [[ -n "$2" ]] || { printf 'Erro: --root exige uma pasta.\n' >&2; return 2; }
        root=$2
        shift 2
        ;;
      --dry-run) dry_run=true; shift ;;
      -h | --help) usage; return 0 ;;
      *) printf 'Erro: argumento desconhecido: %s\n' "$1" >&2; return 2 ;;
    esac
  done
  [[ -d "$root" ]] || { printf 'Erro: pasta inexistente: %s\n' "$root" >&2; return 2; }

  shopt -s nullglob
  for repo in "$root"/*/; do
    repo=${repo%/}
    [[ -e "$repo/.git" ]] || continue
    if [[ ! -d "$repo/.githooks" ]]; then
      without=$((without + 1))
      continue
    fi
    for hook in "$repo"/.githooks/*; do
      [[ -f "$hook" && ! -x "$hook" && "${hook##*/}" != *.* ]] || continue
      not_exec=$((not_exec + 1))
      printf 'AVISO       %s nao e executavel; o Git o ignora\n' "${hook#"$root"/}"
    done
    current=$(git -C "$repo" config --local --get core.hooksPath || true)
    if [[ "$current" == .githooks ]]; then
      already=$((already + 1))
      printf 'ja ligado   %s\n' "$repo"
    elif [[ -n "$current" ]]; then
      other=$((other + 1))
      printf 'mantido     %s (core.hooksPath=%s)\n' "$repo" "$current"
    else
      enabled=$((enabled + 1))
      if [[ "$dry_run" == true ]]; then
        printf 'ligaria     %s\n' "$repo"
      else
        git -C "$repo" config --local core.hooksPath .githooks
        printf 'ligado      %s\n' "$repo"
      fi
    fi
  done
  printf 'ligados=%d ja=%d outro=%d sem-hooks=%d nao-exec=%d\n' "$enabled" "$already" "$other" "$without" "$not_exec"
}

main "$@"
