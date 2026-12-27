# ubuntu-desktop

## Sumario

- [ubuntu-desktop](#ubuntu-desktop)
  - [Sumario](#sumario)
  - [Objetivo](#objetivo)
  - [Estado Atual](#estado-atual)
  - [Aplicativos instalados pelo Ansible](#aplicativos-instalados-pelo-ansible)
  - [Organizacao](#organizacao)
  - [Documentacao](#documentacao)
  - [Instalar em uma maquina nova](#instalar-em-uma-maquina-nova)
    - [1. Instalar Git e ferramentas de download](#1-instalar-git-e-ferramentas-de-download)
    - [2. Clonar o repositorio](#2-clonar-o-repositorio)
    - [3. Instalar o Ansible](#3-instalar-o-ansible)
    - [4. Identificar o disco de dados](#4-identificar-o-disco-de-dados)
    - [5. Criar o inventario privado da maquina](#5-criar-o-inventario-privado-da-maquina)
    - [6. Guardar a senha do sudo no Ansible Vault](#6-guardar-a-senha-do-sudo-no-ansible-vault)
    - [7. Simular](#7-simular)
    - [8. Aplicar](#8-aplicar)
    - [9. Depois da primeira execucao](#9-depois-da-primeira-execucao)
    - [Opcional: assistente de IA antes do Ansible](#opcional-assistente-de-ia-antes-do-ansible)
  - [Contrato Operacional](#contrato-operacional)
  - [Desenvolvimento e Validacao](#desenvolvimento-e-validacao)

## Objetivo

Automacoes Bash, PowerShell e Ansible para configurar e manter Ubuntu Desktop
com execucao previsivel, simulacao segura e documentacao operacional.

Este e o README principal do projeto. O README em `.github/` e auxiliar e serve
somente como mapa das instrucoes do Copilot.

## Estado Atual

Automacao Ansible implementada para Ubuntu Desktop 26.04 LTS amd64. O projeto
instala aplicativos Flatpak, cliente Nextcloud Desktop, ferramentas de terminal,
Podman rootless, DotnetScope e SDKs .NET, PowerShell, Azure CLI, Terraform, kubectl, GitHub CLI,
1Password, VS Code e uv, e aplica as preferencias do desktop GNOME (fundo de
tela, aparencia, dock, energia, privacidade) pela role `desktop`, com ajustes de
hardware definidos por host. A migracao do Snap e opt-in e exige confirmacao
explicita. Discos de dados sao montados de forma persistente
pela role `storage` (fstab por UUID); o playbook nao formata discos.

Aplicacao, check mode e idempotencia ainda precisam ser comprovados em VM Ubuntu
Desktop 26.04 descartavel. Nao execute mutacoes no desktop de trabalho sem
autorizacao e backup.

## Aplicativos instalados pelo Ansible

Lista do estado padrao no Ubuntu Desktop 26.04 amd64. Pacotes de suporte,
bibliotecas e dependencias nao estao listados individualmente.

| Categoria | Aplicativo ou ferramenta | Observacao |
| --- | --- | --- |
| Navegadores | Microsoft Edge e Google Chrome | Edge Flatpak e configurado como navegador padrao para HTML e links HTTP/HTTPS; Chrome via repositorio APT oficial |
| Flatpak | Bruno, Microsoft Edge, Remmina, Flatseal, Extension Manager, ZapZap, Telegram Desktop e Galaxy Buds Client | Instalados em escopo de sistema pelo Flathub; Edge e instalado por padrao |
| Firefox | Firefox Snap | Removido junto com Snap somente se a migracao destrutiva for explicitamente habilitada e confirmada; Firefox Flatpak nao e instalado por padrao |
| Desktop | Visual Studio Code, Tilix, GNOME Software e GNOME Sushi | VS Code pelo repositorio Microsoft; Tilix, GNOME Software e Sushi via APT; Sushi abre a previa do arquivo selecionado com Espaco |
| Senhas | 1Password Desktop e CLI em container | Desktop via APT; funcao e wrapper `op` usam imagem DevOps publica, sem instalar a CLI nativa |
| Containers | Podman rootless e Podman Compose | Sem daemon root; imagens e dados ficam no home do usuario |
| Armazenamento | Discos ext4 e cliente Nextcloud Desktop | Montagem persistente de `/mnt/kingston` pela role `storage` (UUID por maquina); sincronizacao em `/mnt/kingston/Nextcloud` |
| NAS | Cliente CIFS (`cifs-utils`) | Compartilhamento SMB `//nas.lzoca/lincoln` em `/mnt/nas-lincoln` pela role opt-in `nas_mounts`, com automount do systemd ([detalhes](docs/automacao-ansible.md#compartilhamento-smb-do-nas)) |
| VPN | WireGuard CLI e integracao grafica do NetworkManager; Mullvad Desktop e CLI | WireGuard pode ser configurado pelo GNOME Network Settings; Mullvad e instalado sem login nem conexao automatica |
| Desenvolvimento | Git, OpenSSH Client, ZSH e tmux | O Ansible tambem configura Git e ZSH para o usuario e liga os hooks `.githooks` dos clones em `~/projetos` (comando `git-enable-repo-hooks`, [detalhes](docs/automacao-ansible.md#hooks-dos-repositorios-em-projetos)) |
| SDKs e CLIs | DotnetScope 0.5.1, .NET SDK 10 (LTS), PowerShell, Azure CLI, Terraform, kubectl e GitHub CLI | [DotnetScope](https://github.com/lzocateli/DotnetScope) instala os SDKs em `~/.dotnet` com SHA-512 verificado; kubectl usa o repositorio `v1.34` por padrao |
| Terminal | uv, uvx, Oh My Posh com tema Atomic, Oh My Zsh com historico persistente e MesloLGM Nerd Font | Tema e historico configurados pela role Ansible `terminal` |
| Copilot | GitHub Copilot CLI 1.0.91 | Binario standalone instalado no host |
| Claude Code | Claude Code CLI e aliases `cl`, `clc` e `clr` | Repositorio APT oficial Anthropic no canal `stable`; `cl` abre o Claude em tmux persistente, local ou em um host remoto ([detalhes](docs/stack-desenvolvimento.md#sessao-persistente-com-tmux-cl-clc-e-clr)) |
| Node.js | Node, npm, npx e Angular CLI | Funcoes usam `docker.io/lzocateli/devops:cpu-v1` via Podman; imagem preparada pelo Ansible e Angular persistente no home do container |
| SQL Server | SQLCMD v1.10.0 | Funcao `sqlcmd` usa a imagem DevOps via Podman; nao instala o cliente no host |

As funcoes `lh` e `lhr` usam `eza` com cores automaticas. O ZSH carrega o
`.profile` antes do tema customizado `atomic.omp.json`, equivalente ao projeto
de referencia. Veja [o fluxo de containers](docs/stack-desenvolvimento.md#node-em-container-e-copilot-cli-local).

Firefox Snap so e removido quando a migracao do Snap e solicitada com as duas
confirmacoes exigidas; essa operacao tambem remove o Snap e seus dados
configurados pela role. Firefox Flatpak pode ser instalado separadamente com
`flatpak_apps_install_firefox: true`. O Edge Flatpak e instalado por padrao e
definido como navegador principal nos handlers de HTML e HTTP/HTTPS; Chrome
tambem fica instalado e pode ser aberto como alternativa.
Veja a lista canonica e detalhes em
[Aplicativos cobertos pelo Ansible](docs/aplicativos-ansible.md).
O cliente Nextcloud usa `https://meudrive.lzoca/`; o login e a selecao final
da pasta de sincronizacao sao concluidos no assistente grafico.

## Organizacao

| Caminho | Conteudo |
| --- | --- |
| `scripts/bash/` | Scripts e bibliotecas Bash |
| `scripts/powershell/` | Scripts/modulos PowerShell |
| `ansible/` | Playbooks, roles e inventarios |
| `tests/` | Bats, Pester e testes Ansible |
| `docs/` | Guias operacionais; planos em `docs/plan/` |
| `artifacts/` | Logs/temporarios ignorados pelo Git |

Pastas sem implementacao permanecem ausentes. Para orientacoes do Copilot, veja
o [mapa auxiliar de instrucoes](.github/README-copilot.md) e as
[regras gerais](.github/copilot-instructions.md).

## Documentacao

- Diagnóstico, BIOS e inventário pré-formatação da estação ASUS Z490: movidos para o repositório privado `ansible-pves`, em `docs/pve/asus-z490/`
- [Tutorial da stack de desenvolvimento](docs/stack-desenvolvimento.md)
- [Aplicativos cobertos pelo Ansible](docs/aplicativos-ansible.md)
- [Guia operacional da automacao Ansible](docs/automacao-ansible.md)
- [Referencia do Gitconfig gerenciado](docs/README_gitconfig.md)
- [Git hooks e Gitleaks](docs/githooks.md)
- [Plano de implementacao](docs/plan/plano-automacao-ubuntu-desktop.md)
- [Plano de migracao do home para o Kingston](docs/plan/plano-migracao-home-kingston.md)

## Instalar em uma maquina nova

Passo a passo para configurar um Ubuntu Desktop 26.04 LTS amd64 recem-instalado,
executando o Ansible na propria maquina. Requisitos: usuario nao root no grupo
`sudo` (o usuario criado no instalador do Ubuntu ja atende) e acesso a internet.
Para configurar outra maquina pela rede, use o inventario de exemplo com SSH e
consulte o [guia operacional](docs/automacao-ansible.md#inventario).

### 1. Instalar Git e ferramentas de download

```bash
sudo apt update
sudo apt install -y ca-certificates curl git tar
```

### 2. Clonar o repositorio

O repositorio e publico; clone por HTTPS, pois a maquina nova ainda nao tem as
chaves SSH (o Ansible as instala a partir do 1Password no passo 8):

```bash
mkdir -p ~/projetos
git clone https://github.com/lzocateli/ubuntu-desktop.git ~/projetos/ubuntu-desktop
cd ~/projetos/ubuntu-desktop
```

### 3. Instalar o Ansible

O bootstrap instala `uv`, `ansible-core` 2.22.1, `cryptography` 50.0.0,
`pywinrm` e as collections fixadas para o usuario atual, sem `sudo`:

```bash
bash scripts/bash/bootstrap-ansible.sh --help
bash scripts/bash/bootstrap-ansible.sh --dry-run --verbose
bash scripts/bash/bootstrap-ansible.sh
export PATH="$HOME/.local/bin:$PATH"
ansible-playbook --version
```

O `export` vale so para o terminal atual. Nas proximas sessoes, o `.profile` do
Ubuntu ja inclui `~/.local/bin` no PATH. O bootstrap requer Linux/WSL amd64,
Bash 4.4+, `curl`, `tar` e acesso HTTPS.

### 4. Identificar o disco de dados

A pasta sincronizada do Nextcloud fica em um disco de dados proprio de cada
maquina, montado em `/mnt/kingston`. A role `storage` registra o disco no
`/etc/fstab` pelo UUID e o monta de forma persistente; voce so precisa informar
o UUID no inventario (passo 5). A role nunca formata, particiona nem desmonta
discos.

Identifique a particao pelo modelo, tamanho e sistema de arquivos e anote o UUID:

```bash
lsblk -o NAME,MODEL,SIZE,FSTYPE,UUID,MOUNTPOINTS
```

Confira pelo **modelo e tamanho**, nunca pelo nome: o disco do sistema tambem
aparece na lista, e nomes como `/dev/nvme0n1` e `/dev/nvme1n1` podem trocar entre
um boot e outro. Por isso o fstab e a role usam sempre o UUID.

Somente para um disco **novo e vazio**, sem particao, crie uma particao ext4 antes.
**Isso apaga todo o conteudo do disco**: substitua `nvmeX` pelo disco conferido
agora no `lsblk` e nunca execute em um disco com dados:

```bash
DISK=/dev/nvmeXn1   # disco inteiro conferido pelo modelo no lsblk (ATENCAO)
sudo parted --script "$DISK" mklabel gpt mkpart dados ext4 0% 100%
sudo mkfs.ext4 -L dados "${DISK}p1"   # em discos SATA/USB a particao e "${DISK}1"
lsblk -o NAME,MODEL,SIZE,FSTYPE,UUID "$DISK"   # anote o UUID da nova particao
```

Se o GNOME ja montou o disco automaticamente em `/media/...`, desmonte-o pelo
Nautilus ou com `udisksctl unmount -b /dev/disk/by-uuid/<UUID>`: a role recusa
um disco montado em outro caminho. Em uma maquina sem disco de dados, deixe
`storage_mounts: []` e configure o Nextcloud para usar o home conforme
[Cliente Nextcloud](docs/automacao-ansible.md#cliente-nextcloud). Para
montar manualmente, sem Ansible, veja
[Montagem persistente de disco](docs/automacao-ansible.md#montagem-persistente-de-disco).

### 5. Criar o inventario privado da maquina

O inventario privado fica em `ansible/inventories/private/`, que o Git ignora.
Crie um diretorio com o nome da maquina a partir do exemplo:

```bash
HOST=$(hostname)
INV="ansible/inventories/private/$HOST"
mkdir -p "$INV/group_vars" "$INV/host_vars" "$INV/files"
cp ansible/inventories/example/group_vars/all.yml "$INV/group_vars/all.yml"
cp ansible/inventories/example/host_vars/ubuntu-workstation.example.invalid.yml \
  "$INV/host_vars/$HOST.yml"
cat >"$INV/hosts.yml" <<EOF
---
all:
  children:
    workstations:
      hosts:
        $HOST:
          ansible_connection: local
          ansible_user: $USER
EOF
```

Revise os arquivos copiados:

| Arquivo | O que ajustar |
| --- | --- |
| `group_vars/all.yml` | `ubuntu_desktop_user` e `ubuntu_desktop_home` (seu usuario e `/home/<usuario>`), nome e e-mail do Git, chaves SSH do 1Password (`terminal_ssh_key_items`; use `[]` sem 1Password) e hosts SSH |
| `host_vars/<host>.yml` | Itens da maquina fisica: o disco de dados em `storage_mounts` (UUID do passo 4, `path: /mnt/kingston`, `fstype: ext4`) e, para a role `desktop`, hostname, layout do teclado (`[us+intl]` ou `[br]`), escala HiDPI, driver NVIDIA, GRUB, swap, perfil de energia e firewall. Deixe vazio ou `false` o que nao se aplica |

As preferencias do GNOME (fundo de tela, tema, dock, energia etc.) ja vem nos
defaults da role `desktop` e valem para qualquer maquina; veja
[Desktop GNOME](docs/automacao-ansible.md#desktop-gnome-e-ajustes-da-maquina).

### 6. Guardar a senha do sudo no Ansible Vault

O wrapper nao pede a senha do `sudo`; ela fica em um Vault fora do repositorio,
com permissoes restritas:

```bash
SECRETS_DIR="$HOME/.microsoft/usersecrets/ansible"
install -d -m 700 "$SECRETS_DIR"
read -r -s -p 'Senha do Ansible Vault: ' VAULT_PASSWORD
printf '\n'
printf '%s\n' "$VAULT_PASSWORD" >"$SECRETS_DIR/vault-password"
unset VAULT_PASSWORD
chmod 600 "$SECRETS_DIR/vault-password"
ansible-vault create "$SECRETS_DIR/vault.yml" \
  --vault-password-file "$SECRETS_DIR/vault-password"
chmod 600 "$SECRETS_DIR/vault.yml"
```

No editor aberto pelo `ansible-vault`, grave `ansible_become_password: "<senha do sudo>"`.
O `vault-password` guarda a senha que criptografa o `vault.yml`. O wrapper usa
esse diretorio automaticamente. Para editar ou consultar o Vault depois, veja
[Secrets e Ansible Vault](docs/automacao-ansible.md#secrets-e-ansible-vault).

Se o inventario busca chaves SSH ou perfis WireGuard no 1Password, exporte o
token da service account no terminal (**nunca** dentro do Vault ou do inventario):

```bash
read -r -s -p 'OP_SERVICE_ACCOUNT_TOKEN: ' OP_SERVICE_ACCOUNT_TOKEN && export OP_SERVICE_ACCOUNT_TOKEN
```

### 7. Simular

```bash
bash scripts/bash/run-ansible.sh \
  --inventory "ansible/inventories/private/$(hostname)/hosts.yml" \
  --limit "$(hostname)" --dry-run --verbose
```

Sem `--tags`, todas as roles sao avaliadas, exceto a migracao do Snap, que e
opt-in. Revise o plano e o log em `artifacts/logs/`. Em uma maquina limpa,
etapas que dependem de pacotes ainda nao instalados (downloads, SDKs .NET,
configuracoes de aplicativos) sao informadas como pendentes ou puladas: o check
mode nao consegue simula-las por completo.

### 8. Aplicar

```bash
bash scripts/bash/run-ansible.sh \
  --inventory "ansible/inventories/private/$(hostname)/hosts.yml" \
  --limit "$(hostname)"
```

Isso monta o disco de dados de forma persistente, instala os aplicativos e as
ferramentas de desenvolvimento, incluindo o
[DotnetScope](https://github.com/lzocateli/DotnetScope), que instala os SDKs
.NET em `~/.dotnet`. Tambem configura terminal, Git, SSH e o desktop GNOME. Rode o
mesmo comando de novo ao final: a segunda execucao deve terminar com `changed=0`.

**Opcional, destrutivo:** para remover o Snap (inclusive o Firefox Snap e os
dados Snap conhecidos), simule com `--tags all --remove-snap --dry-run` e aplique
com `--tags all --remove-snap --confirm-remove-snap`. A operacao purga `snapd`,
bloqueia sua reinstalacao e nao tem rollback automatico; confirme antes que os
substitutos funcionam. Veja [Remocao do Snap](docs/automacao-ansible.md#remocao-do-snap).

### 9. Depois da primeira execucao

1. Reinicie a maquina: carrega o driver NVIDIA, o hostname, o locale e os novos
   grupos. Confira com `findmnt /mnt/kingston` que o disco montou sozinho.
2. Entre na sessao GNOME: fundo de tela, dock e demais preferencias ja estarao
   aplicados, e o terminal abre com ZSH e Oh My Posh.
3. Abra o Nextcloud Desktop: o assistente ja vem com o servidor
   `https://meudrive.lzoca/` e a pasta `/mnt/kingston/Nextcloud` preenchidos;
   basta autenticar e confirmar. Faca tambem os logins do 1Password e, se usar,
   do Mullvad.
4. Com as chaves SSH instaladas, troque o remoto do repositorio para SSH:

   ```bash
   git -C ~/projetos/ubuntu-desktop remote set-url origin git@github.com:lzocateli/ubuntu-desktop.git
   ```

5. Valide o .NET: `dotnetscope list --installed` e `dotnet --list-sdks`.

Depois da configuracao inicial, rode tags isoladas para mudancas pontuais, por
exemplo `--tags desktop` ou `--tags dotnet`; veja a lista em
[Tags](docs/automacao-ansible.md#tags).

### Opcional: assistente de IA antes do Ansible

O Ansible instala o GitHub Copilot CLI e o Claude Code. Para ter um assistente
ja durante a preparacao, instale o Copilot CLI 1.0.91 manualmente, verificando
o SHA-256 fixado pela automacao:

```bash
(
  set -euo pipefail
  COPILOT_VERSION=1.0.91
  COPILOT_SHA256=0e7a0e85290228afecce4d4eed42fda80c0f5b9c86f433deb246cde1d5eec8e5
  TEMP_DIR="$(mktemp -d)"
  trap 'rm -rf -- "$TEMP_DIR"' EXIT
  curl --fail --silent --show-error --location \
    "https://github.com/github/copilot-cli/releases/download/v${COPILOT_VERSION}/copilot-linux-x64.tar.gz" \
    --output "${TEMP_DIR}/copilot-linux-x64.tar.gz"
  printf '%s  %s\n' "${COPILOT_SHA256}" "${TEMP_DIR}/copilot-linux-x64.tar.gz" |
    sha256sum --check
  tar -xzf "${TEMP_DIR}/copilot-linux-x64.tar.gz" -C "${TEMP_DIR}"
  install -d "$HOME/.local/bin"
  install -m 0755 "${TEMP_DIR}/copilot" "$HOME/.local/bin/copilot"
)
export PATH="$HOME/.local/bin:$PATH"
copilot --version
```

## Contrato Operacional

- Bash: `--help`/`-help`, `--dry-run`/`-dryrun`, `--verbose`.
- PowerShell: `-Help`, `Get-Help`, `-DryRun`, `-WhatIf`, `-Verbose`.
- Ansible: wrapper com ajuda propria e simulacao via `--check --diff`; inventario
  explicito e `--limit` para execucao real.
- Secrets: Ansible Vault externo ao repositorio, com senha fora de argumentos e logs.
- Ajuda nao altera estado; simulacao nao aplica mudancas, exceto auditoria local.
- Logs em console e `artifacts/logs/`, sem credenciais; falhas retornam nao zero.
- Cada automacao documenta objetivo, dependencias e exemplos conforme o
  [roteiro operacional](.github/instructions/documentation.instructions.md).

## Desenvolvimento e Validacao

Leia regras da tecnologia antes de implementar. Git e necessario para obter o
repositorio. Bats, ShellCheck, shfmt e yamllint vem da role `base`; ansible-lint,
Molecule, Pester e PSScriptAnalyzer vem da tag `project_tools` da role
`terminal`, no escopo do usuario
([detalhes](docs/automacao-ansible.md#ferramentas-de-validacao-do-projeto)).
Nenhuma ferramenta e instalada durante ajuda ou dry-run.

| Tecnologia | Verificacoes |
| --- | --- |
| Bash | `bash -n`, ShellCheck, shfmt e Bats |
| Git hooks | Gitleaks 8.30.1 via Podman e testes Bats com stub |
| PowerShell | Parser, PSScriptAnalyzer e Pester |
| Ansible | yamllint, ansible-lint, syntax-check, check mode e idempotencia; Molecule para roles |

Declare versao/SO de PowerShell; controller Ansible usa Linux/WSL. Teste mutacoes
somente em ambiente descartavel autorizado. Instrucoes nao substituem testes e
revisao; gates de CI serao definidos quando existirem automacoes concretas.
