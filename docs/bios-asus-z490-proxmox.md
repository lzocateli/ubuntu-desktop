# BIOS ASUS ROG STRIX Z490-G GAMING para Proxmox VE e energia remota

## Sumário

- [Objetivo e escopo](#objetivo)
- [Antes de começar](#antes)
- [Navegação no UEFI](#navegacao)
- [Passo 1 — Atualizar o firmware](#passo-1)
- [Passo 2 — Partir dos padrões otimizados](#passo-2)
- [Passo 3 — Configurar menu a menu](#passo-3)
- [Passo 4 — Salvar e conferir](#passo-4)
- [Ligar remotamente (Wake-on-LAN)](#wol)
- [Desligar e reiniciar remotamente](#desligar)
- [Limites do acesso remoto](#limites)
- [Validação](#validacao)
- [Problemas e recuperação](#recuperacao)

<a id="objetivo"></a>
## Objetivo e escopo

Configurar o UEFI da placa **ASUS ROG STRIX Z490-G GAMING** (sem Wi-Fi) com
**Intel Core i5-10400** para hospedar o **Proxmox VE 9** com as VMs RHEL 10
e Windows 11 descritas em [diagnostico-proxmox-asus.md](diagnostico-proxmox-asus.md),
e permitir **ligar, desligar e reiniciar a máquina pela rede**.

- Estado desejado: VT-x e VT-d ativos, boot UEFI puro com AHCI, console do host
  na iGPU, sem overclock, sem travar à espera de teclado, Wake-on-LAN pela
  Intel I225-V e religamento após queda de energia.
- Os caminhos seguem o layout do UEFI ASUS da série Z490 e o manual do modelo;
  os nomes podem mudar um pouco entre versões de BIOS. Se uma opção não
  estiver no caminho indicado, use a busca (`F9`, quando existir) ou consulte
  o [manual oficial](https://www.asus.com/supportonly/rog%20strix%20z490-g%20gaming/helpdesk_manual/).
  Este roteiro **não foi executado** nesta placa; registre o resultado de cada passo.
- Fora do escopo: overclock, RAID Intel RST, PXE e passthrough (procedimento no PVE).

<a id="antes"></a>
## Antes de começar

1. Conclua o backup restaurável do checklist do diagnóstico. Os ajustes da
   BIOS não apagam discos, mas **`SATA Mode` = AHCI e `CSM` desligado impedem
   que o Windows atual inicialize** se ele tiver sido instalado em outro modo.
2. Separe teclado USB com fio, monitor e um pendrive FAT32 para o firmware.
3. Tenha um cabo de vídeo para a **saída da placa-mãe** (HDMI ou DisplayPort do
   painel traseiro): ao definir a iGPU como vídeo primário, a imagem do POST
   passa para essa saída.
4. Anote ou fotografe as telas atuais (ordem de boot, ventoinhas, RGB). A
   pilha CMOS mede 3,20 V; os ajustes devem persistir sem alimentação.
5. Ligue o cabo de rede de gestão na porta **Intel I225-V onboard**. Os
   adaptadores Realtek USB não acordam a máquina pela BIOS.

<a id="navegacao"></a>
## Navegação no UEFI

| Tecla | Ação |
| --- | --- |
| `Del` (ou `F2`) repetidamente no POST | Entrar no UEFI |
| `F7` | Alternar entre **EZ Mode** e **Advanced Mode** (use Advanced) |
| `F5` | Carregar padrões otimizados |
| `F10` | Salvar e reiniciar, após mostrar a lista de alterações |
| `F3` | My Favorites |
| `Esc` | Voltar ou sair sem salvar |

Abas do Advanced Mode: `My Favorites`, `Main`, `Ai Tweaker`, `Advanced`,
`Monitor`, `Boot`, `Tool` e `Exit`.

<a id="passo-1"></a>
## Passo 1 — Atualizar o firmware

Faça **antes** de configurar: a atualização da BIOS restaura os padrões e
apagaria seus ajustes.

1. **Ainda no Windows**, baixe na [página de BIOS da ASUS](https://www.asus.com/supportonly/rog%20strix%20z490-g%20gaming/helpdesk_bios/)
   o **Intel ME Update Tool 14.1.79.2540** e execute-o primeiro, como a ASUS
   orienta para sair da BIOS 0607. Sem ME atualizado, não aplique a 3401.
   Antes do update, a versão era **14.0.33.1125** (`Main` → `ME FW Version`;
   também em `Advanced` → `PCH-FW Configuration`).

   > **Erro `Please check MEI Driver is installed.`** Nesta máquina o
   > dispositivo `Intel(R) Management Engine Interface #1` estava com status
   > OK e driver 2406.5.5.0, apesar do aviso do utilitário ASUS. A causa exata
   > da checagem não foi confirmada. O update foi aplicado diretamente pelo
   > utilitário Intel, em terminal **administrador**, dentro de
   > `E:\MEUpdateTool\FW`:
   >
   > ```powershell
   > .\FWUpdLcl64.exe -FWVER
   > .\FWUpdLcl64.exe -FWVER ME.bin
   > .\FWUpdLcl64.exe -f .\ME.bin -allowsv
   > ```
   >
   > Resultado em 21/12/2026: antes 14.0.33.1125, pacote 14.1.79.2540; o
   > gravador retornou código 0 e a leitura posterior reportou
   > **14.1.79.2540**. Reinicie o Windows e confirme a mesma versão no UEFI
   > (`Main` → `ME FW Version`) antes de gravar a BIOS 3401.
2. Baixe a BIOS **3401** do modelo **sem `(WI-FI)`**, confira o hash publicado
   e copie o arquivo `.CAP` para a raiz do pendrive FAT32.
3. No UEFI: `Tool` → `ASUS EZ Flash 3 Utility` → `via Storage Device(s)` →
   selecione o pendrive e o arquivo → confirme.

**Arquivos já baixados (21/12/2026).** Estão no disco USB Ventoy, em
`ASUS-Z490-G\` (a letra `E:` pode mudar conforme os USBs conectados), com SHA-256 conferido contra a API de suporte da ASUS:

| Arquivo | SHA-256 |
| --- | --- |
| `ROG-STRIX-Z490-G-GAMING-ASUS-3401.zip` (BIOS 3401, 19/08/2026) | `18F88CCF19D411CB93418B2425226EBCFDD7161C12C623D6BC9B59746BD839C8` |
| `BIOS-3401\ROG-STRIX-Z490-G-GAMING-ASUS-3401.CAP` (16 MiB, extraído) | `567202A753FC8B068B9B08E9D7D7D8F562BC0F314B80A1908B3D7F964A177402` |
| `MEUpdateTool_14.1.79.2540v5_T.zip` (01/09/2026) | `75C5EFE983CFB0C4C9E75830B3E1D1287E0E6ADCF93D97194ACBAAAC15746BFE` |

`MEUpdateTool.exe` e `BIOSRenamer.exe` estão assinados pela ASUSTeK, e
`FWUpdLcl*.exe` pela Intel (Authenticode `Valid`).

**Limitação do disco Ventoy:** a partição de dados do Ventoy é **exFAT**, e a
ASUS exige **FAT32** para EZ Flash e USB BIOS FlashBack. A partição
`VTOYEFI` (FAT, 32 MiB, cerca de 4 MiB livres) é o boot do Ventoy: não grave
nada nela. Portanto:

- **ME Update Tool:** pode ser executado direto de `E:` no Windows, ou copiado
  antes para o disco local.
- **BIOS 3401:** copie `ROG-STRIX-Z490-G-GAMING-ASUS-3401.CAP` para um
  **pendrive separado formatado em FAT32** (MBR, qualquer tamanho até 32 GB é
  o mais compatível). Não reformate o disco Ventoy em FAT32: isso apagaria as
  ISOs e não comportaria arquivos acima de 4 GiB.
- Se o EZ Flash listar o disco `E:` e abrir o `.CAP`, a gravação é aceitável,
  mas não é suportada oficialmente; prefira o pendrive FAT32.
- **FlashBack** (sem CPU/memória ou com BIOS corrompida): execute
  `BIOSRenamer.exe` para gerar `SZ490G.CAP` e use também um pendrive FAT32.

**Pendrive de firmware pronto (21/12/2026).** O SanDisk Cruzer Blade 8 GB
(serial `20042103331B01525DF9`) foi apagado por completo e recriado com
partição única **MBR/FAT32**, rótulo `ASUSBIOS` (cerca de 7,98 GB), dedicado
apenas à atualização de BIOS e firmware. Conteúdo na raiz, com SHA-256 do
`.CAP` conferido após a cópia:

| Item | Uso |
| --- | --- |
| `ROG-STRIX-Z490-G-GAMING-ASUS-3401.CAP` | EZ Flash 3 (`Tool` → `ASUS EZ Flash 3 Utility`) |
| `SZ490G.CAP` | USB BIOS FlashBack (mesmo conteúdo, nome exigido pelo botão) |
| `BIOSRenamer.exe` | Regera o `SZ490G.CAP`, se necessário |
| `MEUpdateTool\` e `.zip` | ME 14.1.79 no Windows, **antes** da BIOS |

Uma cópia de segurança dos mesmos arquivos fica em `D:\ASUS-Z490-G\` (NTFS
interno) até a formatação para o Proxmox. Para recriar o pendrive, formate-o em
FAT32/MBR e copie de novo os itens acima a partir dessa cópia ou do site da ASUS.

Durante e depois da gravação:

1. Não desligue nem reinicie durante a gravação. Use nobreak, se houver.
2. Após o reinício, entre no UEFI e confirme em `Main` → `BIOS Information`
   a versão **3401**.

<a id="passo-2"></a>
## Passo 2 — Partir dos padrões otimizados

`Exit` → `Load Optimized Defaults` (ou `F5`) → `OK`, depois `F10` e volte ao
UEFI com `Del`. Isso elimina ajustes antigos, como XMP e perfis do Armoury
Crate, antes da configuração do servidor.

<a id="passo-3"></a>
## Passo 3 — Configurar menu a menu

### Ai Tweaker

| Opção | Valor | Motivo |
| --- | --- | --- |
| `Ai Overclock Tuner` | **Auto** | Sem XMP/OC. A memória roda a 2666 MT/s, o máximo do i5-10400. |
| `ASUS MultiCore Enhancement` | **Disabled – Enforce All limits** | Mantém os limites de potência da Intel; menos calor e consumo 24/7. |

Mantenha o restante em `Auto`.

### Advanced → CPU Configuration

| Opção | Valor | Motivo |
| --- | --- | --- |
| `Intel (VMX) Virtualization Technology` | **Enabled** | **Obrigatório**: KVM. Hoje está desligado. |
| `Hyper-Threading` | Enabled | Mantém as 12 threads para as VMs. |
| `CPU Power Management Control` → `Intel(R) SpeedStep(tm)` | Enabled | Economia de energia. |
| `CPU Power Management Control` → `Turbo Mode` | Enabled | Desempenho sob demanda. |
| `CPU Power Management Control` → `CPU C-states` | Auto | Economia ociosa; não afeta KVM. |

### Advanced → System Agent (SA) Configuration

| Opção | Valor | Motivo |
| --- | --- | --- |
| `VT-d` | **Enabled** | IOMMU para passthrough da RTX ou de USB. |
| `Above 4G Decoding` (se estiver aqui) | **Enabled** | BARs da GPU em passthrough. |
| `Graphics Configuration` → `Primary Display` | **IGFX** (CPU Graphics) | Console do host na UHD 630; libera a RTX para uma VM. |
| `Graphics Configuration` → `iGPU Multi-Monitor` | **Enabled** | Mantém a iGPU ativa com a RTX instalada. |

### Advanced → PCI Subsystem Settings

Aparece em BIOS mais recentes. Se existir: `Above 4G Decoding` = **Enabled**
e `Re-Size BAR Support` = **Disabled** na linha de base.

### Advanced → PCH Storage Configuration

| Opção | Valor | Motivo |
| --- | --- | --- |
| `SATA Mode Selection` | **AHCI** | **Obrigatório**: Linux e SMART nos SSDs; não usar Intel RST. |
| `SMART Self Test` | Enabled | Alerta de falha de SSD no POST. |
| `Hot Plug` das portas SATA | Disabled | Padrão; discos fixos. |

### Advanced → PCH-FW Configuration

`PTT` = **Enabled**. É opcional para o PVE, cujo vTPM das VMs é emulado.
**Não** use opções de limpar o TPM.

### Advanced → Onboard Devices Configuration

| Opção | Valor | Motivo |
| --- | --- | --- |
| `Intel LAN Controller` | **Enabled** | Porta de gestão e de Wake-on-LAN. |
| `Intel LAN PXE OPROM` | Disabled | Sem boot pela rede. |
| `HD Audio Controller` | Enabled | Opcional; desabilite se o host não usar áudio. |
| `RGB LED lighting` → `When system is in working state` | **On** | RGB com o servidor ligado. Ver RGB no diagnóstico. |
| `RGB LED lighting` → `When system is in sleep, hibernate or soft off states` | Off | Evita luzes com a máquina desligada. |

### Advanced → APM Configuration (energia e acesso remoto)

| Opção | Valor | Motivo |
| --- | --- | --- |
| `ErP Ready` | **Disabled** | **Obrigatório para WoL**: com ErP ativo a placa corta a energia da rede em S5. |
| `Restore AC Power Loss` | **Power On** | Religa após falta de energia; servidor sempre disponível. Use `Last State` se preferir manter desligado quando estava desligado. |
| `Power On By PCI-E` | **Enabled** | **Obrigatório para WoL**: a I225-V é PCIe e acorda a placa. |
| `Power On By RTC` | Disabled | Só habilite se quiser ligar em horário fixo. |

### Advanced → Network Stack Configuration

`Network Stack` = **Disabled** (sem PXE/HTTP boot). Não afeta o WoL.

### Monitor

| Opção | Valor | Motivo |
| --- | --- | --- |
| `Q-Fan Configuration` → perfis das ventoinhas | Standard ou Silent | Sem Fan Xpert no Linux; a curva fica no UEFI. |
| `CPU Fan Speed` | Monitor (não `Ignore`) | Mantém o alerta de falha do cooler. |

### Boot

| Opção | Valor | Motivo |
| --- | --- | --- |
| `Fast Boot` | **Disabled** | Acesso garantido ao UEFI e à ISO por USB. |
| `Next Boot after AC Power Loss` | Normal Boot | Inicialização completa após queda. |
| `Boot Configuration` → `Wait For 'F1' If Error` | **Disabled** | **Importante para acesso remoto**: sem isso o servidor para no POST à espera de teclado. |
| `CSM (Compatibility Support Module)` → `Launch CSM` | **Disabled** | **Obrigatório**: boot UEFI puro. |
| `Secure Boot` → `OS Type` | **Other OS** | Linha de base sem bloqueio de módulos DKMS. Pode reativar (`Windows UEFI mode`) após validar o PVE, que suporta Secure Boot. |
| `Boot Option Priorities` | Pendrive do PVE na instalação; depois **`proxmox`** em primeiro | Boot direto do host. |

### Tool

| Opção | Valor | Motivo |
| --- | --- | --- |
| `ASUS Armoury Crate` → `Download & Install ARMOURY CRATE app` | **Disabled** | Impede a injeção do instalador Windows pelo firmware. |
| `ASUS User Profile` | Salvar como `pve-base` | Restaurar a configuração depois de um Clear CMOS ou de uma atualização. |

<a id="passo-4"></a>
## Passo 4 — Salvar e conferir

1. `F10`: revise a lista de alterações exibida e confirme.
2. Se não houver imagem, mova o cabo para a saída da placa-mãe (iGPU).
3. Volte ao UEFI e salve o perfil `pve-base` em `Tool` → `ASUS User Profile`.
4. Instale o PVE e confira no shell do host:

```bash
grep -cw vmx /proc/cpuinfo          # maior que zero
ls -l /dev/kvm                      # existe
dmesg | grep -Ei 'DMAR|IOMMU'       # IOMMU ativo
mokutil --sb-state                  # SecureBoot disabled (linha de base)
```

<a id="wol"></a>
## Ligar remotamente (Wake-on-LAN)

A BIOS só mantém a porta energizada. O Linux precisa deixar a I225-V
**armada** antes de desligar, porque o driver `igc` pode zerar o modo.

### 1. Armar a placa no Proxmox

```bash
ip -br link                          # identifique a porta física da I225-V, ex.: enp5s0
ethtool enp5s0 | grep -i wake        # esperado: "Supports Wake-on: ...g" e "Wake-on: g"
```

Para persistir, edite `/etc/network/interfaces` e acrescente `post-up` no
bloco da **interface física** (não no `vmbr0`):

```text
iface enp5s0 inet manual
        post-up /usr/sbin/ethtool -s enp5s0 wol g
```

Aplique com `ifreload -a`, confira `Wake-on: g` e repita após um reinício.
Depois de editar a rede pela interface web, confirme que a linha permaneceu.
O `ethtool` vem instalado no PVE. Opcionalmente, registre o MAC no nó para
uso por outros nós: `pvenode config set --wakeonlan d4:5d:64:b8:38:ea`.

### 2. Enviar o pacote mágico de outra máquina na mesma rede

MAC da Intel I225-V onboard desta máquina: **`D4:5D:64:B8:38:EA`**.

Linux (pacote `wakeonlan`, instalado separadamente):

```bash
wakeonlan d4:5d:64:b8:38:ea
```

Windows PowerShell, sem instalar nada:

```powershell
$mac = 'D4-5D-64-B8-38-EA' -split '[:-]' | ForEach-Object { [byte]('0x' + $_) }
$packet = [byte[]](@(0xFF) * 6 + $mac * 16)
$udp = [System.Net.Sockets.UdpClient]::new()
$udp.EnableBroadcast = $true
[void]$udp.Send($packet, $packet.Length, '255.255.255.255', 9)
$udp.Close()
```

O pacote é broadcast de camada 2: só funciona **na mesma rede local**.

### 3. Ligar de fora de casa

Não encaminhe portas UDP de broadcast na Internet. Use uma destas opções:

- VPN (WireGuard/Tailscale) até um equipamento sempre ligado na mesma LAN e
  envie o pacote a partir dele;
- função Wake-on-LAN do roteador, se existir, acessada por VPN ou com MFA;
- tomada inteligente + `Restore AC Power Loss = Power On`: desligar e religar
  a tomada liga a máquina. Use **somente com o host já desligado**.

### 4. Teste

1. Desligue o host pela interface web ou com `poweroff`.
2. Confirme que o LED de link da porta continua aceso com a máquina desligada.
3. Envie o pacote e aguarde o boot; acesse `https://pve01.example.invalid:8006`.

<a id="desligar"></a>
## Desligar e reiniciar remotamente

Ao desligar o nó, o serviço `pve-guests` desliga as VMs primeiro. O
**QEMU Guest Agent** é recomendado para um desligamento mais confiável e
integração com o host; instale-o dentro das VMs e habilite
`Options` → `QEMU Guest Agent` = Enabled. Sem o agente, o Proxmox envia um
evento ACPI de desligamento, cujo resultado depende do suporte e da
configuração do sistema convidado. Configure também `Start at boot` = Yes e
a ordem/tempo em `Start/Shutdown order`.

| Meio | Desligar | Reiniciar |
| --- | --- | --- |
| Interface web | `Datacenter` → nó → botão `Shutdown` | botão `Reboot` |
| SSH com chave | `ssh root@pve01.example.invalid poweroff` | `... reboot` |
| API com token | `POST /api2/json/nodes/pve01/status` com `command=shutdown` | `command=reboot` |
| Botão físico | Toque curto: o `systemd-logind` faz desligamento limpo | — |

Exemplo de API com token dedicado, apenas com o privilégio `Sys.PowerMgmt`
em `/nodes/pve01`; o segredo vem de variável de ambiente, nunca do script:

```bash
curl --fail --cacert /caminho/ca-do-pve.pem -X POST \
  -H "Authorization: PVEAPIToken=energia@pve!desligar=${PVE_TOKEN_SECRET}" \
  --data command=shutdown \
  https://pve01.example.invalid:8006/api2/json/nodes/pve01/status
```

Não use `-k`/`--insecure`; confie no certificado do PVE ou em uma CA própria.
Não exponha `8006/TCP` nem `22/TCP` à Internet; acesse por VPN.

<a id="limites"></a>
## Limites do acesso remoto

- A plataforma **não tem gerência fora de banda** (IPMI/BMC ou Intel AMT/vPro
  não existem no Z490 com i5-10400). Se o host travar, não há como desligá-lo
  pela rede.
- Contingências: tomada inteligente (corte de energia equivale a puxar o cabo;
  risco de corromper dados, use só com o host travado) ou um KVM-IP com placa
  de controle ATX (ex.: PiKVM), que dá vídeo, teclado e botão de energia
  remotos, inclusive para entrar no UEFI.
- Wake-on-LAN depende do switch manter o link e de a máquina ter desligado
  corretamente. Após falta de energia, o WoL pode falhar até o primeiro boot;
  por isso `Restore AC Power Loss = Power On`.

<a id="validacao"></a>
## Validação

### Conferência pelo Windows, antes de formatar

Em PowerShell **como administrador**, somente leitura (não chame métodos
`Set*` nem `LoadDefaults` dessa classe):

```powershell
$m = Get-CimInstance -Namespace root\WMI -ClassName ASUSManagement | Select-Object -First 1
foreach ($n in 'VT', 'FastBoot', 'StateAfterG3', 'HyperThreading', 'PrimaryDisplay') {
    $r = Invoke-CimMethod -InputObject $m -MethodName GetOptionData -Arguments @{ OptionName = $n }
    '{0,-15} erro={1} valor={2}' -f $n, $r.ErrorCode, $r.Value
}
(Get-CimInstance Win32_Processor).VirtualizationFirmwareEnabled
(Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion
```

Esperado após o tutorial: `VT` = 1, `FastBoot` = 0, `StateAfterG3` = 0
(religa após queda; mapeamento Intel/AMI), `VirtualizationFirmwareEnabled`
= `True` e BIOS `3401`. A Microsoft define `VirtualizationFirmwareEnabled`
como verdadeiro quando o firmware habilitou as extensões de virtualização;
se retornar `False`, confira a opção `VT` no UEFI e não descarte o resultado
por ter Hyper-V ou Segurança Baseada em Virtualização ativos. `ErP Ready` e
`Power On By PCI-E` não são expostos por essa interface: confirme pelos LEDs
da porta com a máquina desligada e com um pacote mágico.

### Checklist

- [ ] `Main` mostra BIOS 3401; perfil `pve-base` salvo.
- [ ] `vmx` presente, `/dev/kvm` existe, IOMMU (DMAR) ativo.
- [ ] POST na saída da placa-mãe; boot direto do `proxmox`, sem pedir `F1`.
- [ ] `ethtool` mostra `Wake-on: g` após reinício.
- [ ] Desligar pela web, ligar por WoL e acessar a interface web.
- [ ] Desligar pela tomada e religar: a máquina liga sozinha (`Power On`).
- [ ] VMs desligam limpas com o nó e voltam com `Start at boot`.
- [ ] Data/hora e ajustes persistem com a máquina fora da tomada.

<a id="recuperacao"></a>
## Problemas e recuperação

| Sintoma | Causa provável | Ação |
| --- | --- | --- |
| Sem imagem após salvar | Vídeo primário passou para a iGPU | Ligue o monitor na saída da placa-mãe. Persistindo, Clear CMOS. |
| Não entra no UEFI | Fast Boot ou boot rápido do SO | Desligue pela fonte, religue e pressione `Del`; no PVE, `systemctl reboot --firmware-setup`. |
| `/dev/kvm` ausente | VMX desligado ou resetado após atualização | Revise `Advanced` → `CPU Configuration`; carregue o perfil `pve-base`. |
| Não acorda por WoL | ErP ativo, `Power On By PCI-E` desligado, `Wake-on: d` ou cabo em adaptador USB | Revise APM, `ethtool`, o cabo na I225-V e o LED de link com a máquina desligada. |
| Para no POST com mensagem | `Wait For 'F1'` ativo ou erro de ventoinha | Desative a espera por `F1`; verifique o cooler, não ignore o alerta. |
| Windows antigo não inicia | AHCI/CSM alterados | Esperado; o disco será formatado. Para voltar, restaure os padrões (`F5`). |
| Configuração corrompida | Ajuste incorreto ou falha de gravação | `Load Optimized Defaults`; se não der POST, Clear CMOS conforme o manual e recarregue `pve-base`. |
| Falha na atualização da BIOS | Queda de energia ou arquivo errado | Use **BIOS FlashBack** conforme o manual, com o arquivo renomeado pelo utilitário da ASUS. Não existe rollback automático. |
