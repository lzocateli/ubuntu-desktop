# Diagnóstico da estação ASUS — Proxmox VE, RHEL 10 e Windows 11

## Sumário

- [Escopo e parecer](#escopo)
- [Inventário físico e lógico](#inventario)
- [Pilha da BIOS e firmware](#firmware)
- [Estado atual: virtualização e Wake-on-LAN](#estado-atual)
  - [Evidências das telas da BIOS](#fotos-bios)
- [Ajustes da BIOS para o Proxmox](#bios)
- [Software ASUS no Windows e no Linux](#software)
- [RGB no Proxmox](#rgb)
- [Configuração de referência do PVE e das VMs](#configuracao)
- [Checklist antes de apagar os discos](#checklist)
- [Aceite e recuperação](#aceite)
- [Evidências e referências](#referencias)

<a id="escopo"></a>
## Escopo e parecer

Coleta de **21/12/2026** na estação física ASUS, com Windows 11 Pro x64 22H2
(build 22621.4317), em sessão PowerShell não elevada (exceto a leitura de
sensores e opções da BIOS, feita elevada e somente leitura). **Reanálise às
12:40 (UTC−3)**, após o boot das 12:35 com a memória reencaixada: os quatro
módulos passaram a ser reconhecidos (32 GiB). O Windows atual é a origem
do inventário, **não** a imagem recomendada para a nova VM. O destino considerado
é **um nó físico Proxmox VE (PVE)** com **duas VMs**, RHEL 10 e Windows 11. Não
é um cluster de dois nós; esse desenho não oferece alta disponibilidade e não
requer virtualização aninhada. O host dispensa sessão gráfica de desktop; preveja
monitor e teclado para firmware, instalação e recuperação local.

**Parecer: apto em princípio para laboratório/uso leve, ainda não liberado
para formatação.** O i5 tem suporte de hardware à virtualização, mas o
**VT-x continua desligado na BIOS** na reanálise, e a BIOS continua na 0607
(ver [estado atual](#estado-atual)). Os dois SSDs apresentam o mesmo `UniqueId`
e ainda não têm diagnóstico SMART. Falta comprovar o backup com restauração.
Com **32 GiB** (4 × 8 GiB, dual-channel), as duas VMs cabem com folga em uso
simultâneo; a expansão de memória deixou de ser pré-requisito.

<a id="inventario"></a>
## Inventário físico e lógico

| Componente | Evidência da coleta |
| --- | --- |
| Placa-mãe | ASUSTeK ROG STRIX Z490-G GAMING, `Rev 1.xx`, chipset Intel Z490. É a variante sem `(WI-FI)` no identificador; o Wi-Fi detectado é USB. Gabinete reportado pelo SMBIOS como desktop. |
| CPU | Intel Core i5-10400 x86-64, 6 núcleos/12 threads, 2,90 GHz base, turbo de até 4,30 GHz segundo a Intel, 12 MiB de cache L3. WMI: `VMMonitorModeExtensions=True`, `SecondLevelAddressTranslationExtensions=True`, `VirtualizationFirmwareEnabled=False` (reconfirmado às 12:40, e a opção `VT` da BIOS lida como `0`); sem hipervisor ativo. `Hyper-Threading` ligado. VT-d é suportado pelo processador, mas seu estado no host não foi medido. |
| Memória | **32 GiB** instalados (34.177.769.472 bytes): **4 × 8 GiB** A-DATA `DDR4 2666`, DDR4-2666 a 1,20 V, sem ECC, todos a 2666 MT/s configurados. SMBIOS: `ChannelA-DIMM1`, `ChannelA-DIMM2`, `ChannelB-DIMM1`, `ChannelB-DIMM2`; os quatro slots ocupados (máximo de 64 GiB, segundo a SMBIOS), **dual-channel**. Na primeira coleta só os dois módulos do canal A eram reconhecidos (16 GiB), por estarem mal encaixados; após o reencaixe, nenhum evento WHEA desde o boot. Ainda assim, rode teste de memória offline (memtest86+ do instalador do PVE) antes do uso contínuo. Sem overclock/XMP na linha de base. |
| iGPU | Intel UHD Graphics 630 `8086:9bc8`, driver Windows `30.0.100.9805`, sem erro PnP. Usa memória compartilhada; a leitura WMI não representa VRAM dedicada. Candidata à saída de vídeo do host. |
| GPU dedicada | NVIDIA GeForce RTX 3070 `10de:2484`, função de vídeo em `01:00.0`; áudio NVIDIA `10de:228b`. `nvidia-smi`: **8.192 MiB**, driver **610.88**, **44 °C** na leitura pontual. O campo WMI `AdapterRAM` não é confiável para essa capacidade. Subsistema PCI `1043:87BE`: fabricação **ASUS**, mapeado na base de IDs do OpenRGB como **ASUS KO RTX 3070 O8G Gaming (V1)**; confirmar pela etiqueta da placa. Estabilidade sob carga não verificada. |
| Ethernet onboard | Intel I225-V `8086:15f3`, MAC **`D4:5D:64:B8:38:EA`** (usado no Wake-on-LAN), driver Windows `2.1.5.7`, conectada a **1 Gbit/s** na coleta. A porta é de classe 2,5 GbE; 2,5 Gbit/s não foram testados. |
| Rede adicional | 2 × Realtek USB GbE `0bda:8153`, ambas com link de 1 Gbit/s; Wi-Fi USB TP-Link `2357:0120`, desconectado. Não usar Wi-Fi nem USB como caminho principal de gestão; validar USB como contingência. |
| Outros dispositivos | Áudio onboard Realtek (ASUS especifica SupremeFX S1220A), áudio digital Intel/NVIDIA, Bluetooth Realtek 5.0, controlador USB Intel e hubs USB, monitores LG HDR WFHD e `S34C65xV`, teclado e mouses HID/Bluetooth. Dispositivos pareados e adaptadores virtuais não são placas físicas adicionais. |
| Expansão da placa | ASUS documenta 2 slots M.2, 6 portas SATA e slots PCIe 3.0. Não apareceu SSD NVMe na coleta. Verificar no manual compartilhamento de portas SATA/M.2 antes de acrescentar SSD. |
| Itens não aferidos | Modelo e potência da fonte, cooler e gabinete, temperatura dos SSDs sob carga (RPM e temperaturas em repouso estão nas [telas da BIOS](#fotos-bios)), medição no consumo de tomada, presença/autonomia do nobreak e gestão fora de banda. Inventariar por inspeção antes do uso contínuo. |

### SSDs e integridade

| Disco no Windows | Dispositivo | Partições e ocupação |
| --- | --- | --- |
| 0 — sistema atual | Lexar SATA SSD, 480.103.981.056 bytes (~447 GiB), firmware `SN4763` | GPT, EFI, MSR, `C:` NTFS (~446 GiB, ~140 GiB livres), recuperação. |
| 1 — dados atuais | Lexar SATA SSD, mesma capacidade e firmware | MBR, `D:` NTFS (~447 GiB, ~297 GiB livres). |

- Os dois estavam `Healthy`/`OK` na camada Windows. Essa leitura **não**
  atesta desgaste ou integridade NAND. SMART, horas de uso, temperaturas e
  erros não corrigidos não foram lidos: os provedores CIM negaram acesso.
- O log Sistema registrou **um aviso `disk` ID 158** em 21/12/2026, às 09:30
  locais, que se repetiu às 12:31 e às 12:35 na reanálise (um por boot): é o
  efeito do `UniqueId` duplicado, não um erro de I/O. A comparação confirmou que os dois discos compartilham um `UniqueId`
  nas visões `Get-Disk` e `Get-PhysicalDisk`, mas nenhum grupo com serial
  duplicado foi observado em `Get-Disk`. A causa física não foi determinada.
  Não confiar no WWN/ID comum, no nome/modelo ou na ordem `0/1` ou `/dev/sdX`
  para decidir o disco de instalação. Conferir serial na etiqueta, porta SATA
  e conteúdo do disco; rotular os dois e guardar o mapa fora do Git.
- Nos 30 dias consultados, não houve avisos/erros/críticos correspondentes
  de `storahci` ou WHEA. Isso não substitui SMART, teste de RAM nem prova de
  estabilidade. O estado BitLocker de `C:` e `D:` **não foi confirmado**;
  revisar em sessão administrativa, sem expor chaves de recuperação.

### SSH

Cliente OpenSSH para Windows **9.5p1**. Serviço `ssh-agent` parado e
desabilitado. Nenhum `sshd` registrado como serviço na enumeração, binário
ausente do caminho padrão do Windows e sem listener TCP/22 na coleta. Isso
descreve o estado local observado, não prova ausência de implementações em
portas alternativas. Não foram lidos arquivos de chaves, `known_hosts` ou
credenciais. Na migração, inventariar as dependências do SSH privadamente,
configurar chaves por finalidade e verificar fora de banda as novas impressões
digitais dos hosts. Não copiar chaves privadas ou senhas para o repositório.

<a id="firmware"></a>
## Pilha da BIOS e firmware

**Pilha RTC/CMOS (VBAT): 3,20 V — estado bom, sem necessidade de troca.**
Leitura de 21/12/2026, 12:51:58 UTC, com a máquina ligada, diretamente do
monitor de hardware Nuvoton da placa (família NCT679x; ID `0xC1` no registro
`0x58`; o `NCT6798D` é inferido pelo modelo da placa, não lido) pela interface
WMI `root\WMI:ASUSHW` da própria ASUS, em sessão elevada.
Foi usado apenas o método de leitura `asio_hw_fun21` (`Bank`/`Index` de entrada,
`Data` de saída); nenhum método de escrita foi chamado.

| Sensor | Banco/registro | Bruto | Tensão (× 16 mV) | Referência |
| --- | --- | --- | --- | --- |
| **VBAT (pilha CMOS)** | 4 / `0x88` | 200 | **3,200 V** | CR2032 nominal 3,0 V |
| +3.3V (3VCC) | 4 / `0x83` | 206 | 3,296 V | 3,3 V ± 5 % |
| +3V Standby (3VSB) | 4 / `0x87` | 212 | 3,392 V | 3,3 V ± 5 % |

- O bit 0 do registro `0x5D` (banco 0) estava em `1`: o monitoramento de VBAT
  estava habilitado, portanto o valor não é resíduo de canal desligado.
- A escala de 16 mV (8 mV do ADC × divisor interno 1/2) foi validada pelos
  trilhos de 3,3 V, que resultaram em valores plausíveis.
- **Interpretação:** uma CR2032 nova mede aproximadamente 3,2 V a 3,3 V
  em aberto; considere troca abaixo de ~2,8 V ou se data e ajustes se
  perderem. 3,20 V indica pilha **saudável**. Não existe porcentagem padronizada
  para pilha RTC. Por convenção deste relatório, a escala linear 2,8 V = 0 % e
  3,3 V = 100 % resulta em **≈ 80 %**, valor só indicativo.
- Limites: leitura pontual, resolução de ±16 mV, com a fonte ligada (pilha
  praticamente sem carga). Uma pilha muito gasta pode cair sob carga com a
  máquina desligada da tomada. O tipo físico (CR2032) segue a especificação
  ASUS e não foi confirmado por inspeção.
- Reprodução: no UEFI, `Monitor` → `Voltage Monitor` (quando exibido); no PVE,
  `sensors` após carregar o driver `nct6775` mostra `in8`/`Vbat`.

Antes de alterar o firmware, registre ordem de boot, AHCI, PTT/Secure Boot,
virtualização, seleção da iGPU e curvas das ventoinhas. Após a formatação,
confira se data e ajustes do UEFI persistem antes de o NTP corrigir o relógio.

O firmware instalado é **AMI/ASUS 0607**; o SMBIOS indica maio de 2020 e
a ASUS lista a publicação em junho de 2020. A página do modelo lista
**3401** (19/08/2026), com recomendação de atualizar **Intel ME para
14.1.79.2540 antes** e disponibiliza `MEUpdateTool` `14.1.79.2540v5`.
A versão do ME era **14.0.33.1125** na tela `Main` (`ME FW Version`, fotos
de 21/12/2026). Em 21/12/2026 foi atualizado pelo utilitário Intel
`FWUpdLcl64.exe` para **14.1.79.2540**, confirmado por leitura posterior
(`-FWVER`, código de saída 0). Reinicie e confirme a versão no UEFI antes de
aplicar a BIOS 3401. Revise as instruções oficiais e eventuais pré-requisitos
para sair da 0607 **antes de apagar o Windows**, depois de testar o backup,
com alimentação estável. Não use firmware da variante Wi-Fi. Secure Boot
aparece desligado no registro do Windows; o cmdlet de checagem direta e as
consultas do TPM tiveram acesso negado. Confirme
Secure Boot e PTT no UEFI, sem limpar o TPM nem apagar suas chaves.

<a id="bios"></a>
## Ajustes da BIOS para o Proxmox

**Resumo:** placa **ASUS ROG STRIX Z490-G GAMING** (sem Wi-Fi, chipset Z490,
BIOS 0607) com **Intel Core i5-10400** (Comet Lake, 6C/12T, UHD 630).
**É obrigatório configurar a BIOS:** o Windows reporta a virtualização
(VT-x) **desligada** no firmware, e sem ela o Proxmox não executa VMs com KVM.

**Tutorial passo a passo:** [bios-asus-z490-proxmox.md](bios-asus-z490-proxmox.md),
com os menus do UEFI, a ordem (ME → BIOS 3401 → padrões → ajustes), o
Wake-on-LAN e o desligamento remoto. Resumo das decisões:

- **Obrigatório:** `Intel (VMX) Virtualization Technology` = Enabled,
  `SATA Mode Selection` = AHCI, `Launch CSM` = Disabled.
- **Recomendado:** `VT-d` e `Above 4G Decoding` = Enabled; `Primary Display` =
  IGFX com `iGPU Multi-Monitor`; `Fast Boot` e `Wait For 'F1' If Error` =
  Disabled; sem XMP/OC e `ASUS MultiCore Enhancement` respeitando os limites
  Intel; `Secure Boot` → `OS Type` = Other OS na linha de base; download
  do Armoury Crate pelo firmware = Disabled.
- **Energia remota:** `ErP Ready` = Disabled, `Power On By PCI-E` = Enabled,
  `Restore AC Power Loss` = Power On, Wake-on-LAN armado no Linux com
  `ethtool ... wol g`. A plataforma não tem IPMI/AMT; travamentos exigem
  acesso físico, tomada inteligente ou KVM-IP.

No PVE 9, o IOMMU Intel vem ativo por padrão no kernel; não é preciso editar
o GRUB para `intel_iommu=on`, apenas confirmar com `dmesg | grep -i DMAR`.

<a id="estado-atual"></a>
## Estado atual: virtualização e Wake-on-LAN

Reanálise de 21/12/2026, 12:40 (UTC−3), após o boot das 12:35. As opções da
BIOS foram lidas pela interface WMI da ASUS `root\WMI:ASUSManagement`,
método **`GetOptionData`** (somente leitura), em sessão elevada. Os métodos
`Set*` não foram chamados. Nomes de opção que a interface não reconhece
retornam `ErrorCode=14`.

| Item | Leitura | Estado | Ação |
| --- | --- | --- | --- |
| Versão da BIOS | `0607` (28/05/2020) | **Não atualizada** | Atualizar ME e BIOS 3401 **antes** de configurar; a atualização volta os padrões. |
| VT-x (`Intel (VMX) Virtualization Technology`) | Opção `VT` = `0`; WMI `VirtualizationFirmwareEnabled=False`; sem hipervisor | **Desligado** | `Advanced` → `CPU Configuration` → **Enabled**. Sem isso, o Proxmox não roda VMs. |
| VT-d | Opção não exposta pela WMI | Não verificado | Conferir no UEFI; no PVE, `dmesg \| grep -i DMAR`. |
| Hyper-Threading | Opção `HyperThreading` = `1` | Ligado | Manter. |
| Fast Boot | Opção `FastBoot` = `1` | **Ligado** | `Boot` → `Fast Boot` → **Disabled**. |
| Restore AC Power Loss | Opção `StateAfterG3` = `1` | Provavelmente **Power Off** (padrão Intel/AMI: 0 = ligar, 1 = permanecer desligado; mapeamento não documentado pela ASUS) | `Advanced` → `APM Configuration` → **Power On**. |
| ErP Ready | Opção não exposta pela WMI | **Não verificável pelo SO** | Conferir no UEFI: **Disabled**. |
| Power On By PCI-E | Opção não exposta pela WMI | **Não verificável pelo SO** | Conferir no UEFI: **Enabled**. |
| Primary Display | Opção `PrimaryDisplay` = `0` | Provavelmente `Auto` | Definir **IGFX** no UEFI. |
| WoL no driver Windows (I225-V) | `Ativar com Magic Packet` = Habilitado; `Ativar com Magic Packet no S5` = Habilitado; `Despertar quando padrão coincide` = Habilitado; I225-V em `powercfg /devicequery wake_armed` | **Habilitado** | Vale só para o Windows atual. No Proxmox, armar com `ethtool -s <iface> wol g`. |
| Inicialização Rápida do Windows | `HiberbootEnabled=0` | Desligada | Nada a fazer: o desligamento é completo (S5), como deve ser para WoL. |
| Estados de energia | S3, hibernação e suspensão híbrida disponíveis; S0 Modern Standby indisponível | — | Compatível com WoL a partir de S3/S5. |
| Pilha CMOS | VBAT bruto `200` (3,200 V); 3VCC 3,312 V; 3VSB 3,392 V | Saudável, igual à 1ª leitura | — |

**Conclusão:** **a virtualização não está habilitada**, e as alterações não
chegaram a ser salvas na BIOS (VT, Fast Boot e a versão 0607 não mudaram).
O **Wake-on-LAN está pronto no Windows**, mas a parte da BIOS (`ErP Ready`
desligado e `Power On By PCI-E` ligado) não pode ser confirmada pelo sistema
operacional. Dois testes práticos fecham a dúvida:

1. Desligue pelo Windows (`Iniciar` → `Desligar`) e veja se os LEDs da porta
   de rede da placa continuam acesos. LED apagado indica ErP ativo ou WoL
   desligado.
2. De outra máquina na mesma rede, envie o pacote mágico para
   `D4:5D:64:B8:38:EA` (comando PowerShell em
   [bios-asus-z490-proxmox.md](bios-asus-z490-proxmox.md#wol)). A máquina
   deve ligar.

Siga o [tutorial da BIOS](bios-asus-z490-proxmox.md) e, ao final, salve com
`F10` conferindo a lista de alterações exibida antes de confirmar.

<a id="fotos-bios"></a>

### Evidências das telas da BIOS (fotos de 21/12/2026)

Fotos tiradas pelo usuário entre 11:23 e 12:08 (horário local), antes e
depois do reencaixe da memória. Os valores foram transcritos das imagens.
Alguns campos de lista aparecem desalinhados dos rótulos nas fotos, por isso
os itens marcados com "conferir" devem ser confirmados na própria tela.

| Tela | Campo | Valor na foto | Observação |
| --- | --- | --- | --- |
| EZ Mode | BIOS | 0607, CPU i5-10400 | Coincide com o SMBIOS. |
| EZ Mode (relógio 01/01/2020 00:49) e Main (11:23) | Memória | 16384 MB; DIMM_A1/A2 A-DATA 8192 MB, DIMM_B1/B2 `N/A` | Antes do reencaixe: apenas 2 módulos detectados. |
| EZ Mode (12:05) | Memória | **32768 MB**, 4 × A-DATA 8192 MB 2666 MHz | Depois do reencaixe; coincide com a leitura do Windows. |
| EZ Mode (relógio 01/01/2020 00:49) | X.M.P. | **Enabled** – `XMP DDR4-2667 16-18-18-38-1.20V` | Ligado antes do reencaixe. |
| EZ Mode (12:05) | X.M.P. | **Disabled** | Voltou ao padrão: indica `Load Defaults`/reset ou alteração não salva. |
| EZ Mode | Relógio | Uma foto mostra **01/01/2020 00:49** | Data de fábrica: típico de reset de CMOS (jumper/pilha retirada ou falha de POST com a memória). A VBAT está em 3,20 V, então observe se a data persiste após acertá-la. |
| EZ Mode (12:05) | Temperaturas | CPU 30 °C; placa-mãe 28 °C | Repouso no UEFI. |
| EZ Mode | Ventoinhas | CPU FAN ~1527–1644 RPM; CHA1 ~755–792 RPM; VRM HS FAN ~617–623 RPM; CHA2, W_PUMP+ e CPU OPT `N/A` | Sem ventoinha nos conectores `N/A`. |
| EZ Mode | Armazenamento | SSDs Lexar 480 GB nas portas **SATA6G_5 e SATA6G_6** | Mapeamento porta ↔ disco para a instalação do Proxmox. |
| EZ Mode | Intel RST | **Off** (AHCI) | Correto para Proxmox/ZFS. |
| EZ Mode (12:05) | Boot Priority | Vazio na captura | Conferir após conectar o pendrive do Proxmox. |
| Ai Tweaker | Ai Overclock Tuner | Auto | Mantido; DRAM Frequency Auto. |
| Ai Tweaker | ASUS MultiCore Enhancement | `Auto – Lets BIOS Optimize` (status Disabled) | O tutorial recomenda `Disabled – Enforce All limits` para servidor. |
| Advanced → CPU Configuration (11:25) | Intel (VMX) Virtualization Technology | **Enabled** (conferir) | **Diverge** da leitura do SO às 12:40 (`VT=0`). |
| Advanced → CPU Configuration (11:25) | Intel VT-x / SMX (informativos) | Supported / Not Supported | Capacidades do processador, não opções. |
| Advanced → CPU Configuration (11:25) | SGX / Tcc Offset Time Window / Hardware Prefetcher / Adjacent Cache Line Prefetch | Disabled / Auto / Enabled / Enabled | Valores lidos com o desalinhamento de uma linha da foto. |
| Advanced → CPU Configuration (11:25) | Active Processor Cores / Hyper-Threading / MonitorMWait | All / Enabled / Enabled | Adequado para Proxmox. |
| Advanced → CPU Configuration (11:25) | CPU Signature / Microcode Revision | `0xA0653` / `CC` (0xCC) | Assinatura CPUID do Comet Lake e revisão de microcódigo carregada pela BIOS 0607. |
| Main (11:23) | ME FW Version | **14.0.33.1125** (foto; atualizado depois para 14.1.79.2540, confirmado por software) | Confirmar 14.1.79.2540 no UEFI após reiniciar, antes da BIOS 3401. |
| Main (11:23) | Build Date / EC / LED EC1 / PCH Stepping | 05/29/2020 / `MBEC-CML-0315` / `AULA3-6K75-0203` / A0 | Inventário do firmware auxiliar. |
| Extras | ASUS SP / Cooler score | SP 126 / 150 pts | Informativo. |

**Interpretação da divergência do VMX:** a foto mostra VMX `Enabled` às 11:25,
mas às 12:40 o Windows lê `VT=0` e `VirtualizationFirmwareEnabled=False`. Junto
com o XMP, que passou de Enabled para Disabled, e a data de fábrica no relógio,
o mais provável é que o reencaixe da memória tenha provocado reset/`Load
Defaults` (ou que a sessão das 11:2x tenha saído sem `F10`). **Reaplique
todos os ajustes do [tutorial](bios-asus-z490-proxmox.md)** depois do reencaixe,
salve com `F10` e confirme com a
[conferência pelo Windows](bios-asus-z490-proxmox.md#validacao) (`VT=1`,
`VirtualizationFirmwareEnabled=True`) antes de formatar. Não reative o XMP
antes do teste de memória com os 4 módulos (MemTest86 ou `memtester`).

<a id="software"></a>
## Software ASUS no Windows e no Linux

| Local | O que usar e o que evitar |
| --- | --- |
| Windows físico atual | Detectados AI Suite 3 **3.01.10** e, após instalar o Armoury Crate em 21/12/2026, Armoury Crate **6.7.8.0**, AURA Service **3.11.12**, ASUS Framework Service **4.2.6.0**, ROG Live Service **3.7.8.0**, Aura SDK **3.08.02**, HALs AURA (placa, VGA, DRAM) e Sonic Studio Virtual Mixer. A ASUS oferece AI Suite 3 (inclui System Information/EZ Update), Armoury Crate e Aura Creator para Windows x64, além de drivers da placa. São opcionais; para preparação do host, priorize a ferramenta oficial de ME e o método de BIOS indicado no manual. |
| Windows 11 convidado | Instalar drivers VirtIO assinados e QEMU Guest Agent. Se receber a RTX (ASUS KO), usar o driver NVIDIA compatível; o RGB da GPU pode ser controlado ali pelo Armoury Crate ou ASUS GPU Tweak III. Não instalar AI Suite, Fan Xpert, EZ Update, drivers de chipset/ME da placa ou Armoury Crate para gerenciar o host. Utilitário ASUS só se houver periférico ASUS repassado e explicitamente compatível com o aplicativo. |
| Proxmox/Linux físico | Não foi confirmado pacote oficial ASUS de AI Suite, Armoury Crate ou Fan Xpert para Linux neste modelo. Ajustar ventoinhas pelo **Q-Fan do UEFI**. Para diagnóstico, usar `lm-sensors`/`sensors` e `smartmontools`; para firmware, usar o procedimento ASUS pelo UEFI (EZ Flash/FlashBack quando aplicável), não um utilitário de atualização Windows executado em VM ou Wine. `fwupdmgr get-devices` pode consultar suporte se já instalado; não presumir que o modelo esteja no LVFS. |
| RHEL 10 convidado | Nenhum pacote ASUS necessário. Drivers VirtIO do sistema e `qemu-guest-agent`. Sensores da placa não aparecem por padrão na VM; coletar saúde física no host. |

<a id="rgb"></a>
## RGB no Proxmox

### O que controla o RGB hoje

| Componente | Evidência | Controle no Linux/PVE |
| --- | --- | --- |
| Placa-mãe (LEDs onboard e conectores RGB/ARGB) | `AURA LED Controller` USB `0B05:18F3`, status OK | **OpenRGB** suporta: o ID está registrado como `ASUS Aura Motherboard` no detector `AsusAuraUSBController`. |
| GPU ASUS KO RTX 3070 | Subsistema `1043:87BE` | ID presente na base do OpenRGB; o controle passa pelo I²C da GPU e exige driver NVIDIA no sistema que a usa. Na VM com passthrough, use Armoury Crate/GPU Tweak III no Windows. **Não testado.** |
| Memória A-DATA | Part number genérico `DDR4 2666` | Sem evidência de módulos RGB. Os componentes AURA DRAM instalados vêm do Armoury Crate e não provam RGB. |
| Periféricos Logitech | Logitech G HUB 2024.9 | Fora da placa. Em geral guardam o efeito na memória interna; no Linux, `libratbag`/`piper` cobre parte dos mouses. |

O efeito atual é aplicado pelo **AURA Service/Armoury Crate**, apenas no
Windows. Sem software, o controlador da placa volta ao efeito padrão do
firmware (normalmente arco-íris), e a BIOS decide se o RGB acende.
**Antes de formatar**, anote no Armoury Crate o modo, a cor, a velocidade e
o brilho de cada zona, ou exporte prints; não há exportação compatível com
Linux.

### Inventário do Armoury Crate (21/12/2026)

Lido sem alterações em `C:\ProgramData\ASUS\ARMOURY CRATE Diagnosis\MBLedSDK\MBLedSDK.log`
e `C:\Program Files (x86)\LightingService\LastProfile.xml`, após instalar o
Armoury Crate **6.7.8.0** (AURA Service 3.11.12, MBLedSDK 3.00.40).

| Dispositivo Aura | Zonas e LEDs detectados | Uso no OpenRGB |
| --- | --- | --- |
| `Mainboard` (ROG STRIX Z490-G GAMING) | 6 LEDs: `Back IO-1` a `Back IO-4` (tampa do I/O traseiro) e `RGB HEADER-1`/`RGB HEADER-2` (12 V, 4 pinos) | Zonas fixas do controlador `0B05:18F3`. |
| `AddressableStrip` (ARGB 5 V, 3 pinos) | 2 canais (`argb_id` 0 e 1), **Gen1**, até **120 LEDs por canal**, limite total de 500 | Configure o tamanho real de cada fita/ventoinha no OpenRGB (`Resize zone`); o Armoury Crate não informa o número de LEDs conectados em fita Gen1. |
| `Vga` (ASUS KO RTX 3070) | 14 LEDs endereçáveis (`Vga 1_1` a `Vga 1_14`) | Controle via I²C da GPU apenas onde estiver o driver NVIDIA. |
| Memória | Nenhuma zona DRAM detectada | Confirma que os módulos A-DATA não têm RGB. |

Perfil ativo (`LastProfile.xml`): o grupo sincronizado contém **só a GPU**,
com os 14 LEDs em vermelho (`hue` 0, saturação 100 %). A placa-mãe e os
conectores não fazem parte do grupo salvo, portanto seguem o efeito próprio
do controlador. O `MBLedSDK` registra `PLCSupported: bios item not supported`
e um
`create MB HAL fail` transitório seguido de detecção normal da placa. O
primeiro provavelmente indica que esta BIOS não expõe ao software o controle
da iluminação com a máquina desligada; nesse caso, ajuste-o no UEFI.

O AI Suite 3 continua instalado junto do Armoury Crate, e os dois podem
disputar o controle de ventoinhas e sensores. Como a máquina será formatada,
não é preciso corrigir, mas não use esse Windows para validar curvas de
ventoinha.

### Opção A — OpenRGB no host Proxmox (recomendada para a placa)

O RGB funciona com o servidor ligado, sem depender de VM. O OpenRGB não é
pacote Debian/Proxmox oficial: baixe a versão **estável** em
[openrgb.org](https://openrgb.org/releases.html) para **Debian 13 (trixie)
amd64** (base do PVE 9), confira o hash publicado e instale. Use somente o
controlador USB da placa; não habilite acesso SMBus/I²C (`i2c-dev`) no host
sem necessidade, pois escritas incorretas em SMBus podem afetar memória/VRM.

```bash
# Após instalar o .deb (inclui regras udev):
openrgb --noautoconnect --list-devices          # deve listar "ASUS Aura Motherboard"
openrgb --noautoconnect --device 0 --mode static --color 00A0FF   # exemplo
```

Para reaplicar no boot, crie um perfil e um serviço `oneshot`:

```ini
# /etc/systemd/system/openrgb-perfil.service
[Unit]
Description=Aplica perfil RGB da placa ASUS
After=systemd-udev-trigger.service

[Service]
Type=oneshot
ExecStart=/usr/bin/openrgb --noautoconnect --config /etc/openrgb --profile perfil.orp

[Install]
WantedBy=multi-user.target
```

Ajuste os efeitos e grave o perfil com
`sudo openrgb --noautoconnect --config /etc/openrgb --save-profile perfil.orp`;
os
mesmos modos que o Armoury Crate usa (static, breathing, color cycle, rainbow
etc.) estão disponíveis para o Aura USB. Efeitos sincronizados com
áudio/jogos do Armoury Crate não têm equivalente. Ative com
`systemctl enable --now openrgb-perfil.service` e confirme após reinício.
Recuperação: `systemctl disable --now openrgb-perfil.service` e remoção do pacote;
o controlador volta ao padrão do firmware.

### Opção B — Armoury Crate na VM Windows 11

No PVE, faça o passthrough do dispositivo USB `0b05:18f3`
(`Hardware` → `Add` → `USB Device` → `Use USB Vendor/Device ID`) para a VM
101, e instale ali o Armoury Crate. A experiência é idêntica à atual,
mas **o RGB só segue o perfil enquanto a VM estiver ligada**; fora disso, o
controlador volta ao padrão. Não use as opções A e B ao mesmo tempo no
mesmo controlador. Para a GPU, o RGB só é controlável pela VM que recebe a
RTX em passthrough.

### Opção C — Sem software

Na BIOS (`Advanced` → `Onboard Devices Configuration`), mantenha o RGB
ligado com o efeito padrão ou desligue nos estados de trabalho e sleep. É a
opção sem risco nem dependências.

<a id="configuracao"></a>
## Configuração de referência do PVE e das VMs

Use Proxmox VE **9.x amd64** em versão suportada e atualizada, RHEL **10 x86_64**
e Windows 11 **x64** em versão suportada. Instalação por console local ou
console remoto do PVE; administração do host por navegador e SSH em rede de gestão.

| Papel | CPU e RAM iniciais | Armazenamento e dispositivos |
| --- | --- | --- |
| Host PVE | Reservar ~4 GiB como margem inicial (não alocação fixa), acompanhar pressão de memória e CPU. | Boot UEFI, AHCI; instalação simples em SSD validado, ext4 + LVM-thin para laboratório. iGPU para console local. Linux bridge `vmbr0` com Intel I225-V; IP de gestão e DNS reservados, console local de contingência. |
| VM 100 — RHEL 10 | 4 vCPU, 4 GiB RAM para servidor sem GUI, CPU `host` neste nó único. | Q35/OVMF, 64 GiB VirtIO SCSI, NIC VirtIO, QEMU Guest Agent. RHEL 10 exige **x86-64-v3**: o i5-10400 suporta AVX2, mas valide a exposição completa do nível com boot da ISO/guest; não use `kvm64`. Se houver plano de migrar entre nós, escolher um modelo comum que exponha x86-64-v3 e validar em todos. |
| VM 101 — Windows 11 | 4 vCPU, 8 GiB RAM, CPU `host` neste nó único. | Q35/OVMF, disco EFI com chaves Secure Boot, **vTPM 2.0** e 120 GiB VirtIO SCSI; NIC VirtIO, ISO VirtIO e Guest Agent. Validar `msinfo32`, `tpm.msc`, ativação e Windows Update. Verificar licença da VM; a ativação do Windows físico não garante transferência. |

Os discos das VMs são virtuais, não partições dos Windows atuais. **Não
dedicar agora um SSD para cada VM só por serem dois discos.** Após SMART e
identificação inequívoca, escolha o SSD mais íntegro para o host/VMs iniciais.
Mantenha o segundo desconectado durante a instalação, após a conferência do
backup, e reintroduza-o só após validar o host e os IDs disponíveis. Se o
Linux não expuser caminhos persistentes inequívocos, não usar o disco
ambíguo em pool; substituir se não houver solução confiável. Dois SSDs de
mesmo modelo não são backup. Para serviços relevantes, prefira armazenamento
redundante após sanar a colisão e um destino de backup externo ao nó (Proxmox
Backup Server, NAS ou mídia dedicada), com teste de restauração. Alerta para
ocupação do thin pool, inclusive metadados; não contar snapshots como backup.

Conecte a gestão e as VMs à rede cabeada pela bridge; segmente por VLAN/firewall
se houver infraestrutura, sem presumir suporte do switch. Valide o driver
Linux `igc`, a velocidade negociada e a estabilidade do link. Não exponha
`8006/TCP` ou `22/TCP` à Internet. Restrinja por rede/origem, configure acesso
SSH por chave e teste a nova sessão e o console antes de restringir login.

**RTX 3070: opcional, só depois do aceite sem passthrough.** Deixe a UHD 630
como vídeo primário, confirme VT-d/IOMMU e o isolamento do grupo PCIe no
Linux. Se a função de vídeo e a de áudio estiverem em grupo utilizável,
atribua-as juntas a **uma** VM por vez, preferencialmente Windows se a
prioridade for desktop 3D. Não use substituição ACS para contornar isolamento.
Se o grupo incluir hardware indispensável ao host, mantenha GPU virtual
até ter uma topologia segura. Teste reinício da VM, acesso remoto e backup;
passthrough físico limita migração e não substitui o console da iGPU.

<a id="checklist"></a>
## Checklist antes de apagar os discos

- [ ] Backup externo de `C:` e `D:`: dados, configurações e material de
  reativação/recuperação necessários. Verificar BitLocker em ambas as unidades,
  guardar chaves fora do repositório se aplicável, e testar a restauração de
  arquivos dos dois volumes. Se for necessário voltar ao Windows físico,
  fazer imagem com partições EFI/recuperação, além dos dados de `D:`.
- [ ] Relacionar etiqueta, serial, porta SATA e volume; investigar evento 158 e
  validar SMART dos dois SSDs. Se houver erro não corrigível ou indicativo
  de falha, proteger os dados e substituir o SSD antes de usá-lo no host.
- [x] Pilha RTC medida: VBAT 3,20 V em 21/12/2026 (ver [firmware](#firmware)).
- [x] Memória reencaixada: 4 × 8 GiB (32 GiB) reconhecidos em dual-channel,
  sem WHEA desde o boot das 12:35 de 21/12/2026.
- [ ] Registrar temperaturas, RPM, fonte e condições
  de energia. Testar memória offline (32 GiB), sem erros, e estabilidade térmica com
  carga controlada em janela de manutenção; não testar carga antes do backup.
- [ ] Anotar o efeito RGB atual do Armoury Crate (modo, cor, velocidade, brilho
  por zona) para recriá-lo depois (ver [RGB](#rgb)).
- [ ] Avaliar atualização da ASUS, aplicar os [ajustes da BIOS](#bios) — em
  especial **Intel Virtualization Technology (VT-x)**, ainda desligada na
  reanálise das 12:40 ([estado atual](#estado-atual)), além de Fast Boot,
  ErP, Power On By PCI-E e Restore AC Power Loss — e confirmar VT-d se for usar passthrough. Validar boot em
  UEFI, AHCI, console via iGPU e política de energia após queda. Evitar XMP/OC
  na linha de base; só habilitar religamento automático se adequado ao local.
- [ ] Preparar imagens oficiais de PVE, RHEL, Windows e VirtIO, verificar
  integridade conforme o fornecedor, separar mídia de recuperação e garantir
  console físico disponível. Registrar privadamente o endereçamento de gestão.
- [ ] Conferir serial e capacidade do **único** SSD-alvo conectado no
  instalador. **A instalação apaga as partições desse SSD**. Parar se não
  houver confirmação do backup restaurável ou se a identificação for ambígua.

<a id="aceite"></a>
## Aceite e recuperação

Antes de formatar, é possível usar Linux live sem montar os discos Windows.
Depois de instalar, repita as leituras no PVE com o console disponível. Os
comandos abaixo são de consulta; SMART e logs do kernel podem exigir root.
Use as ferramentas se já disponíveis (`smartctl`, `lspci`, `ethtool`,
`sensors`); não é necessário iniciar testes nem instalar pacotes para
executar este diagnóstico documental.

```bash
lscpu
grep -m1 -w vmx /proc/cpuinfo
ls -l /dev/kvm
lspci -nnk
lsblk -d -o NAME,PATH,MODEL,SIZE,TRAN
sudo smartctl --scan
# Exemplo: substituir /dev/sdX pelo caminho já conferido do SSD.
sudo smartctl -x /dev/sdX
sudo dmesg | grep -Ei 'DMAR|IOMMU|igc'
ls -l /sys/kernel/iommu_groups/
ip -br link
sensors
```

Grave evidências privadas onde haja controle de acesso; `smartctl -x` pode
mostrar serial/WWN e os logs podem conter identificadores. Não anexe saídas
brutas ao Git. Não use `/dev/sdX` como identificador persistente. `vmx` e
`/dev/kvm` devem estar presentes antes de instalar VMs; grupos IOMMU são
critério adicional somente para passthrough. No PVE, confira a versão via
`pveversion -v`, o armazenamento via `pvesm status` e conectividade via
interface web de outra estação autorizada.

**Aceite:** inicializar as duas VMs simultaneamente; verificar que o RHEL
instala/arranca com x86-64-v3 e registra a assinatura adequada, e que o
Windows reconhece vTPM 2.0, Secure Boot, VirtIO e ativação. Testar rede, SSH
apenas onde necessário, desligamento limpo via Guest Agent, reinício do nó,
espaço e RAM livres sob carga típica. Restaurar o backup de cada VM em ID
temporário, rede isolada, sem conflitos com as VMs de origem; incluir os
discos EFI e vTPM e guardar à parte chaves de recuperação se houver BitLocker.

**Recuperação:** se o host perder rede, use console/iGPU e restaure a
configuração da bridge. Se o passthrough falhar, remova a atribuição da VM
pelo console/gerência do PVE e volte ao vídeo virtual; reverta apenas
alterações de binding que tenham sido feitas para esse teste. Se o SSD
falhar, reinstale o PVE em mídia íntegra e restaure as VMs do backup externo.
Não conte com rollback automático da formatação ou do Intel ME/BIOS; falha
de firmware deve seguir o procedimento FlashBack ou suporte do fabricante.

<a id="referencias"></a>
## Evidências e referências

- Executados no Windows: `Get-CimInstance` (sistema, placa, firmware, CPU,
  memória, dispositivos, gráficos e sondas), `Get-PhysicalDisk`, `Get-Disk`,
  `Get-Partition`, `Get-Volume`, `Get-StorageReliabilityCounter`,
  `Get-NetAdapter -Physical`, `Get-WinEvent`, `Get-Service`, `ssh -V`,
  `Get-NetTCPConnection`, `nvidia-smi`, consulta de firmware/TPM/BitLocker e
  leitura das entradas de software ASUS. Sem instalar software, alterar
  configurações, reiniciar ou acessar outros hosts.
- Executado em sessão elevada (UAC aprovado): leitura do monitor de hardware
  via `Invoke-CimMethod -Namespace root\WMI -ClassName ASUSHW` com
  `asio_hw_fun21`, somente leitura, para VBAT, 3VCC, 3VSB e identificação do chip.
- Reanálise (12:40): `Win32_PhysicalMemory`, `Win32_PhysicalMemoryArray`,
  `Win32_Processor`, `Get-NetAdapterAdvancedProperty`, `powercfg /devicequery`,
  `powercfg /a` e, em sessão elevada, `ASUSManagement.GetOptionData` e
  `GetBootOrder` (somente leitura; nenhum método `Set*` ou `LoadDefaults`).
- Fotos das telas da BIOS de 21/12/2026, 11:23–12:08, enviadas pelo usuário
  (EZ Mode, Ai Tweaker, CPU Configuration, PCH-FW). Estão transcritas em
  [evidências das telas](#fotos-bios); as imagens não foram versionadas.
- Não executados: inspeção física, multímetro na pilha, autotestes SMART, testes
  offline de memória, testes de carga, boot Linux/PVE/VMs e restauração.
  Cada um permanece como etapa de aceite, não como resultado aprovado.
- [ASUS: placa e recursos](https://rog.asus.com/motherboards/rog-strix/rog-strix-z490-g-gaming-model/),
  [manual do modelo](https://www.asus.com/supportonly/rog%20strix%20z490-g%20gaming/helpdesk_manual/),
  [BIOS e Intel ME](https://www.asus.com/supportonly/rog%20strix%20z490-g%20gaming/helpdesk_bios/) e
  [drivers e utilitários](https://www.asus.com/supportonly/rog%20strix%20z490-g%20gaming/helpdesk_download/).
- [OpenRGB: releases](https://openrgb.org/releases.html) e
  [código-fonte](https://gitlab.com/CalcProgrammer1/OpenRGB) (`AsusAuraUSBControllerDetect.cpp`: `0x18F3`; `pci_ids.h`: `0x87BE`).
- [Intel: Core i5-10400](https://www.intel.com/content/www/us/en/products/sku/199271/intel-core-i510400-processor-12m-cache-up-to-4-30-ghz/specifications.html).
- [Proxmox: requisitos do PVE](https://www.proxmox.com/en/products/proxmox-virtual-environment/requirements) e
  [opções de VM/QEMU](https://pve.proxmox.com/pve-docs/chapter-qm.html).
- [Red Hat: considerações para adoção do RHEL 10](https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/considerations_in_adopting_rhel_10/) e
  [Microsoft: requisitos do Windows 11](https://www.microsoft.com/en-us/windows/windows-11-specifications).
