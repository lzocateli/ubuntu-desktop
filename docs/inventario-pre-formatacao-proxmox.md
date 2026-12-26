# Inventário pré-formatação — Windows 11 → Proxmox VE

Inventário da estação ASUS ROG STRIX Z490-G antes da formatação para Proxmox VE, usado para escolher o que instalar na VM Windows 11 (16 GiB de RAM). Versão sanitizada: veja [Coleta local](#coleta-local) para o que foi omitido.

## Sumário

- [Como usar este inventário](#como-usar-este-inventário)
- [VM Windows 11 com 16 GiB](#vm-windows-11-com-16-gib)
- [Antes de formatar](#antes-de-formatar)
- [Coleta local](#coleta-local)
  - [Hardware: sistema e firmware](#sistema-e-firmware)
  - [Discos físicos](#discos-físicos)
  - [Softwares registrados](#softwares-registrados-msi-exe-runtimes-e-componentes)
  - [Pacotes Microsoft Store, MSIX e AppX](#pacotes-microsoft-store-msix-e-appx-do-perfil-atual)
  - [Extensões do VS Code](#extensões-do-vs-code-no-perfil-atual)
  - [Complemento da coleta](#complemento-da-coleta)
    - [Catálogo winget](#catálogo-winget-base-para-reinstalação)
    - [Perfis do VS Code](#perfis-do-vs-code)
    - [WSL, Docker e máquinas virtuais](#wsl-docker-e-máquinas-virtuais-discos-a-preservar)
  - [Limites do inventário](#limites-do-inventário)

## Como usar este inventário

Use o catálogo para decidir o que reinstalar, o que apenas arquivar e o que deve permanecer no host físico. Uma entrada pode representar um aplicativo, runtime, atualização, driver ou componente auxiliar. Registro, pacotes AppX e pastas de ferramentas podem listar o mesmo programa mais de uma vez. O inventário não é um backup nem certifica que um aplicativo funcione na VM.

## VM Windows 11 com 16 GiB

- Comece com **16 GiB de RAM e 4 vCPU**, avaliando a disponibilidade de RAM do host para o Proxmox e outras VMs. Use Windows 11 x64 em uma versão ainda suportada.
- Use Q35, OVMF/UEFI com chaves de Secure Boot, disco EFI e vTPM 2.0. Use controladora VirtIO SCSI, interface VirtIO, drivers assinados e QEMU Guest Agent. Dimensione o disco de acordo com os programas e os dados que decidir restaurar.
- Instale primeiro drivers virtuais, atualizações e ferramentas essenciais. Reinstale clientes de armazenamento e ferramentas de desenvolvimento conforme o uso. Não restaure drivers do chipset, Intel ME ou utilitários da placa-mãe na VM. Instale o driver NVIDIA somente se a VM receber a GPU por passthrough.
- Confirme os direitos de ativação antes da migração: a ativação do Windows físico não garante a da VM. Guarde as chaves de recuperação do BitLocker separadamente, inclusive se ativar criptografia no convidado.
- Trate a capacidade, o particionamento e os dispositivos abaixo como referência do ambiente físico, não como configuração a replicar. Veja também o [diagnóstico da estação](./diagnostico-proxmox-asus.md) e o [guia de UEFI](./bios-asus-z490-proxmox.md).
- A consulta atual do Windows reportou a virtualização no firmware como desativada (`VirtualizationFirmwareEnabled=False`). Antes de instalar a VM, confira Intel VT-x no UEFI e `/dev/kvm` no Proxmox; confira VT-d/IOMMU separadamente se for usar passthrough.

## Antes de formatar

- Copie este documento e os dados para mídia externa ou armazenamento confiável, fora dos discos a formatar. Abra a cópia em outro dispositivo e teste a restauração de uma amostra. Desconecte o disco de backup antes de instalar o Proxmox.
- Confira arquivos locais e não sincronizados: áreas de trabalho, downloads, projetos Git sem push, pastas fora do perfil, pastas de nuvem com arquivos somente online, perfis do navegador, e-mail e máquinas virtuais. Copie os discos do WSL Ubuntu, do Docker e das VMs Hyper-V listados em [WSL, Docker e máquinas virtuais](#wsl-docker-e-máquinas-virtuais-discos-a-preservar) e confirme que não há commits, branches ou arquivos sem push nos projetos Git.
- Guarde licenças, chaves de recuperação, certificados com chave privada, credenciais e dados de MFA em armazenamento seguro separado. Recrie as configurações sensíveis a partir dos respectivos backups, não a partir deste relatório.
- Identifique o disco do Proxmox pelo modelo e tamanho, confira a tabela de partições abaixo e confirme fisicamente o disco antes de apagar. Se houver discos parecidos, não confie apenas no índice do Windows. Depois de montar a VM, teste rede, ativação, reinício, acesso a dados e backup/restauração antes de apagar a última cópia.
- Nesta estação, os **dois SSDs são Lexar 480 GB do mesmo modelo**. Nesta coleta, o disco 0 é GPT e contém `C:` e a partição EFI; o disco 1 é MBR e contém `D:`. Identifique-os fisicamente e desconecte o disco a preservar antes de instalar o Proxmox.

## Coleta local

<!-- início dos dados gerados -->
Coleta: 2026-12-26 22:58:22 UTC. Consultas do Windows e do perfil atual, sem elevação, instalação, rede externa ou alteração de configurações. Esta é a versão sanitizada publicada no repositório; o relatório integral, com rede, dispositivos, serviços e estado de projetos, fica somente local em `artifacts/`.

Não foram lidos conteúdo de documentos, variáveis de ambiente sensíveis, chaves de produto/recuperação, senhas de Wi-Fi, tokens, números de série, endereços MAC, argumentos de tarefas ou perfis de outras pessoas. Foram omitidos desta versão: configuração de rede, dispositivos e drivers, impressoras, serviços, tarefas agendadas, itens de inicialização, ativação, Defender, firewall, extensões de navegador e estado dos projetos Git.

### Sistema e firmware

| Item | Valor |
| --- | --- |
| Windows | Microsoft Windows 11 Pro |
| Vers&#227;o | 22H2 |
| Build | 22621.4317 |
| Arquitetura | 64 bits |
| Fabricante | ASUS |
| Placa-m&#227;e | ASUSTeK COMPUTER INC. ROG STRIX Z490-G GAMING Rev 1.xx |
| BIOS | 3401 (2026-05-26) |
| Firmware de boot | UEFI (`Get-ComputerInfo`) |
| RAM utiliz&#225;vel (GiB) | 31.83 |
| Hipervisor detectado | False |
| Regi&#227;o | pt-BR |
| Fuso hor&#225;rio | E. South America Standard Time |
| Idiomas preferidos | en-US |

### Processador e virtualização

| Name | NumberOfCores | NumberOfLogicalProcessors | VMMonitorModeExtensions | SecondLevelAddressTranslationExtensions | VirtualizationFirmwareEnabled |
| --- | --- | --- | --- | --- | --- |
| Intel(R) Core(TM) i5-10400 CPU @ 2.90GHz | 6 | 12 | True | True | False |

### Módulos de RAM

| DeviceLocator | Manufacturer | PartNumber | GiB | Speed | ConfiguredClockSpeed |
| --- | --- | --- | --- | --- | --- |
| ChannelA-DIMM1 | A-DATA | DDR4 2666            | 8 | 2666 | 2666 |
| ChannelA-DIMM2 | A-DATA | DDR4 2666            | 8 | 2666 | 2666 |
| ChannelB-DIMM1 | A-DATA | DDR4 2666            | 8 | 2666 | 2666 |
| ChannelB-DIMM2 | A-DATA | DDR4 2666            | 8 | 2666 | 2666 |

### Vídeo

| Name | DriverVersion | VideoModeDescription | Status |
| --- | --- | --- | --- |
| Intel(R) UHD Graphics 630 | 30.0.100.9805 | 1920 x 1080 x 4294967296 cores | OK |
| NVIDIA GeForce RTX 3070 | 32.0.16.1088 | — | OK |

### Discos físicos

| Number | FriendlyName | BusType | PartitionStyle | GiB | IsBoot | IsSystem | HealthStatus |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | Lexar 480GB SSD | SATA | GPT | 447.13 | True | True | Healthy |
| 1 | Lexar 480GB SSD | SATA | MBR | 447.13 | False | False | Healthy |

### Partições

| DiskNumber | PartitionNumber | DriveLetter | Type | GiB | IsBoot | IsSystem |
| --- | --- | --- | --- | --- | --- | --- |
| 0 | 1 | — | System | 0.1 | False | True |
| 0 | 2 | — | Reserved | 0.02 | False | False |
| 0 | 3 | C | Basic | 446.3 | True | False |
| 0 | 4 | — | Recovery | 0.72 | False | False |
| 1 | 1 | D | IFS | 447.13 | False | False |

### Volumes

| DriveLetter | FileSystem | DriveType | GiB | LivreGiB | HealthStatus |
| --- | --- | --- | --- | --- | --- |
| — | NTFS | Fixed | 0.72 | 0.07 | Healthy |
| C | NTFS | Fixed | 446.3 | 133.88 | Healthy |
| D | NTFS | Fixed | 447.13 | 297.34 | Healthy |

### Secure Boot

| Habilitado |
| --- |
| False |

### TPM

| Presente | Versão | Fabricante | Versão do firmware | Pronto para armazenamento |
| --- | --- | --- | --- | --- |
| Sim | 2.0 | Intel | 500.14.1079.2540 | Sim |

Fonte: `tpmtool getdeviceinformation`. A consulta CIM do TPM exigiu privilégios adicionais.

### Softwares registrados (MSI, EXE, runtimes e componentes)

| Nome | Vers&#227;o | Editor | Origem | Sistema | Instalado |
| --- | --- | --- | --- | --- | --- |
| Zoho Mail - Desktop 1.6.1 | 1.6.1 | Zoho Mail | M&#225;quina 64 bits | False | — |
| 7-Zip 24.08 (x64) | 24.08 | Igor Pavlov | M&#225;quina 64 bits | False | — |
| Armoury Crate Service | 6.7.8.0 | ASUSTeK COMPUTER INC. | M&#225;quina 64 bits | False | 2026-12-21 |
| Ledger Wallet 2.145.0 | 2.145.0 | Ledger Wallet Team | M&#225;quina 64 bits | False | — |
| Cisco Packet Tracer 8.2.1 64Bit | 8.2.1.118 | Cisco Systems, Inc. | M&#225;quina 64 bits | False | 2023-04-25 |
| Docker Desktop | 4.63.0 | Docker Inc. | M&#225;quina 64 bits | False | — |
| Git | 2.47.1 | The Git Development Community | M&#225;quina 64 bits | False | 2024-11-26 |
| Greenshot 1.2.10.6 | 1.2.10.6 | Greenshot | M&#225;quina 64 bits | False | 2022-12-30 |
| Microsoft Visual Studio 2010 Tools for Office Runtime (x64) | 10.0.60910 | Microsoft Corporation | M&#225;quina 64 bits | False | — |
| Pacote de Idiomas do Microsoft Visual Studio 2010 Tools for Office Runtime (x64) - Portugu&#234;s (Brasil) | 10.0.60910 | Microsoft Corporation | M&#225;quina 64 bits | False | — |
| Microsoft 365 Apps para Grandes Empresas - pt-br | 16.0.20625.20254 | Microsoft Corporation | M&#225;quina 64 bits | False | — |
| Fotos | 26.218.1108.0006 | Microsoft Corporation | M&#225;quina 64 bits | False | — |
| Microsoft OneDrive | 26.218.1108.0006 | Microsoft Corporation | M&#225;quina 64 bits | False | — |
| Microsoft Visual C++ 2013 x64 Additional Runtime - 12.0.40664 | 12.0.40664 | Microsoft Corporation | M&#225;quina 64 bits | True | 2022-12-30 |
| WD_BLACK AN1500 | 1.0.14.0 | ENE TECHNOLOGY INC. | M&#225;quina 64 bits | True | 2022-12-29 |
| Microsoft Visual C++ 2010  x64 Redistributable - 10.0.40219 | 10.0.40219 | Microsoft Corporation | M&#225;quina 64 bits | False | 2025-05-06 |
| Patriot Viper DRAM RGB | 1.0.9.8 | Patriot Memory | M&#225;quina 64 bits | True | 2024-12-24 |
| ASUS AURA Extension Card HAL | 1.1.0.20 | ASUSTeK COMPUTER INC. | M&#225;quina 64 bits | True | 2024-12-24 |
| Microsoft .NET Runtime - 8.0.34 (x64) | 64.136.61665 | Microsoft Corporation | M&#225;quina 64 bits | True | 2026-12-24 |
| ROG Live Service | 3.7.8.0 | ASUSTek COMPUTER INC. | M&#225;quina 64 bits | False | 2026-12-21 |
| ASUS AURA Motherboard HAL | 1.5.0.2 | ASUSTeK COMPUTER INC. | M&#225;quina 64 bits | True | 2024-12-24 |
| ENE_EHD_M2_HAL | 1.0.13.0 | ENE TECHNOLOGY INC. | M&#225;quina 64 bits | True | 2024-12-24 |
| AniMe Matrix MB EN | 1.0.1 | ASUS | M&#225;quina 64 bits | False | 2024-12-24 |
| PowerShell 7-x64 | 7.6.11.0 | Microsoft Corporation | M&#225;quina 64 bits | True | 2026-12-21 |
| Logitech G HUB | 2024.9.649333 | Logitech | M&#225;quina 64 bits | False | — |
| Microsoft Visual C++ 2013 x64 Minimum Runtime - 12.0.40664 | 12.0.40664 | Microsoft Corporation | M&#225;quina 64 bits | True | 2022-12-30 |
| Google Chrome | 159.0.8154.113 | Google LLC | M&#225;quina 64 bits | False | 2026-12-21 |
| ROGFontInstaller | 1.0.0 | ASUS | M&#225;quina 64 bits | False | 2024-12-24 |
| Microsoft Visual C++ 2022 X64 Minimum Runtime - 14.50.35719 | 14.50.35719 | Microsoft Corporation | M&#225;quina 64 bits | True | 2026-08-29 |
| Microsoft .NET Host - 8.0.34 (x64) | 64.136.61665 | Microsoft Corporation | M&#225;quina 64 bits | True | 2026-12-24 |
| DaVinci Resolve | 18.1.20006 | Blackmagic Design | M&#225;quina 64 bits | False | 2022-12-30 |
| ASUS AURA VGA Component | 0.0.7.0 | ASUSTek COMPUTER INC.  | M&#225;quina 64 bits | True | 2024-12-24 |
| Microsoft Visual Studio 2010 Tools for Office Runtime (x64) Language Pack - PTB | 10.0.60910 | Microsoft Corporation | M&#225;quina 64 bits | True | 2025-05-06 |
| DaVinci Resolve Control Panels | 2.0.6.0 | Blackmagic Design | M&#225;quina 64 bits | False | 2022-12-30 |
| Universal Holtek RGB DRAM | 1.0.0.7 | PD | M&#225;quina 64 bits | True | 2024-12-24 |
| Logi Options+ | 3.10.1050079 | Logitech | M&#225;quina 64 bits | False | — |
| Windows Subsystem for Linux | 3.0.5.0 | Microsoft Corporation | M&#225;quina 64 bits | True | 2026-12-21 |
| Patriot Viper M2 SSD RGB | 1.1.0.3 | Patriot Memory | M&#225;quina 64 bits | True | 2024-12-24 |
| 1Password | 8.10.54 | Agilebits Inc. | M&#225;quina 64 bits | False | 2024-11-26 |
| Office 16 Click-to-Run Extensibility Component | 16.0.20625.20254 | Microsoft Corporation | M&#225;quina 64 bits | True | 2026-12-24 |
| Office 16 Click-to-Run Localization Component | 16.0.20625.20254 | Microsoft Corporation | M&#225;quina 64 bits | True | 2026-12-24 |
| Kingston AURA DRAM Component | 1.1.36 | KINGSTON COMPONENTS INC. | M&#225;quina 64 bits | True | 2024-12-24 |
| PHISON HAL | 1.0.9.0 | PHISON Electronics Corp. | M&#225;quina 64 bits | True | 2022-12-29 |
| ASUS Aac_GmAcc HAL | 1.0.12.0 | ASUSTek COMPUTER INC. | M&#225;quina 64 bits | True | 2024-12-24 |
| Intelbras SIM Next 1.23.7 | 1.23.7 | Intelbras | M&#225;quina 64 bits | False | 2024-05-30 |
| Aura Wallpaper Service | 2.1.6.0 | ASUSTeK COMPUTER INC. | M&#225;quina 64 bits | False | 2025-07-29 |
| Microsoft Teams Meeting Add-in for Microsoft Office | 1.26.25904 | Microsoft | M&#225;quina 64 bits | False | 2026-12-24 |
| Quick Share | 1.0.2757.0 | Google LLC | M&#225;quina 64 bits | False | 2026-12-20 |
| Microsoft .NET Host FX Resolver - 6.0.36 (x64) | 48.144.23141 | Microsoft Corporation | M&#225;quina 64 bits | True | 2024-12-27 |
| Adobe Acrobat (64-bit) | 26.003.22210 | Adobe | M&#225;quina 64 bits | False | 2026-12-20 |
| Microsoft Visual C++ 2022 X64 Additional Runtime - 14.50.35719 | 14.50.35719 | Microsoft Corporation | M&#225;quina 64 bits | True | 2026-08-29 |
| Azure Developer CLI | 1.3.200 | Microsoft Corporation | M&#225;quina 64 bits | True | 2023-10-02 |
| NVIDIA Broadcast Voice Driver 1.0.1.13 | 1.0.1.13 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2025-02-06 |
| NVIDIA Driver de gr&#225;ficos 610.88 | 610.88 | NVIDIA Corporation | M&#225;quina 64 bits | False | 2026-12-21 |
| Aplicativo NVIDIA 11.0.1.163 | 11.0.1.163 | NVIDIA Corporation | M&#225;quina 64 bits | False | 2024-11-26 |
| NVIDIA MessageBus 3 for NvApp | 3.13 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| NVIDIA Backend | 11.0.1.163 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| NvCpl | 1.0 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| NVIDIA Optimus Update 39.5.0.0 | 39.5.0.0 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| NVIDIA Software do sistema PhysX 9.23.1019 | 9.23.1019 | NVIDIA Corporation | M&#225;quina 64 bits | False | 2024-11-26 |
| NVIDIA FrameView SDK 1.4.10624.35034762 | 1.4.10624.35034762 | NVIDIA Corporation | M&#225;quina 64 bits | False | 2024-11-26 |
| NVIDIA Install Application | 2.1002.461.0 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2026-12-21 |
| NVIDIA Container | 1.41 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| NVIDIA LocalSystem Container | 1.41 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| NVIDIA Session Container | 1.41 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| NVIDIA User Container | 1.41 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| NVIDIA NvDLISR | 1.0 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| NVIDIA Broadcast 2.0.1 | 2.0.1 | NVIDIA Corporation | M&#225;quina 64 bits | False | 2025-05-12 |
| OTA Dependencies | 0.8.1.0 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2025-05-12 |
| NVIDIA Watchdog Plugin for NvContainer | 1.41 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| NVIDIA Telemetry Client | 19.4.12.0 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| Camera (NVIDIA Broadcast) | 2.0.1 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2025-05-12 |
| NVIDIA ShadowPlay 11.0.1.0 | 11.0.1.0 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| NVIDIA Update Core | 39.5.0.0 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| NVIDIA Virtual Audio 4.65.0.3 | 4.65.0.3 | NVIDIA Corporation | M&#225;quina 64 bits | True | 2024-11-26 |
| AURA DRAM Component | 1.1.27 | ASUS | M&#225;quina 64 bits | True | 2024-12-24 |
| Blackmagic RAW Common Components | 2.8 | Blackmagic Design | M&#225;quina 64 bits | False | 2022-12-30 |
| AURA lighting effect add-on x64 | 0.0.68 | ASUSTek COMPUTER INC. | M&#225;quina 64 bits | False | 2026-12-21 |
| Microsoft Update Health Tools | 5.72.0.0 | Microsoft Corporation | M&#225;quina 64 bits | False | 2023-11-14 |
| Microsoft .NET Runtime - 6.0.36 (x64) | 48.144.23141 | Microsoft Corporation | M&#225;quina 64 bits | True | 2024-12-27 |
| Microsoft Visual Studio 2010 Tools for Office Runtime (x64) | 10.0.60915 | Microsoft Corporation | M&#225;quina 64 bits | True | 2025-05-06 |
| ASUS Aura SDK | 3.08.02 | ASUSTeK COMPUTER INC. | M&#225;quina 64 bits | True | 2026-12-21 |
| Microsoft .NET Host FX Resolver - 8.0.34 (x64) | 64.136.61665 | Microsoft Corporation | M&#225;quina 64 bits | True | 2026-12-24 |
| Logi Plugin Service | 6.5.0.3860 | Logitech | M&#225;quina 64 bits | False | 2026-12-26 |
| Microsoft .NET Host - 6.0.36 (x64) | 48.144.23141 | Microsoft Corporation | M&#225;quina 64 bits | True | 2024-12-27 |
| ASUS Ambient HAL | 7.26.0.0 | ASUSTeK COMPUTER INC. | M&#225;quina 64 bits | True | 2026-12-21 |
| ENE RGB HAL | 1.1.53.0 | Ene Tech. | M&#225;quina 64 bits | True | 2024-12-24 |
| ASUS AIOFan HAL | 1.4.2.0 | ASUSTek COMPUTER INC. | M&#225;quina 64 bits | True | 2024-12-24 |
| Windows Subsystem for Linux Update | 5.10.102.1 | Microsoft Corporation | M&#225;quina 64 bits | False | 2025-05-27 |
| IP Utility 1.0.1 | 1.0.1 | Intelbras S/A | M&#225;quina 32 bits | False | — |
| IP Utility Next 1.0.1 | 1.0.1 | Intelbras S/A | M&#225;quina 32 bits | False | — |
| K-Lite Codec Pack 18.6.5 Full | 18.6.5 | KLCP | M&#225;quina 32 bits | False | 2024-11-26 |
| Logi Download Assistant | 2.0.1020 | Logitech | M&#225;quina 32 bits | False | — |
| Copilot | 159.0.4402.78 | Microsoft Corporation | M&#225;quina 32 bits | False | 2026-12-23 |
| Microsoft Edge | 159.0.4402.78 | Microsoft Corporation | M&#225;quina 32 bits | False | 2026-12-23 |
| Microsoft Edge WebView2 Runtime | 159.0.4402.78 | Microsoft Corporation | M&#225;quina 32 bits | True | 2026-12-23 |
| OBS Studio | 30.2.3 | OBS Project | M&#225;quina 32 bits | False | — |
| ASUS AURA Motherboard HAL | 1.5.0.2 | ASUSTeK COMPUTER INC. | M&#225;quina 32 bits | True | — |
| GameSDK Service | 1.0.5.0 | ASUSTek COMPUTER INC. | M&#225;quina 32 bits | False | — |
| Microsoft Visual C++ 2013 Redistributable (x64) - 12.0.40664 | 12.0.40664.0 | Microsoft Corporation | M&#225;quina 32 bits | False | — |
| ENE_EHD_M2_HAL | 1.0.13.0 | ENE TECHNOLOGY INC. | M&#225;quina 32 bits | True | — |
| Microsoft Visual C++ v14 Redistributable (x86) - 14.50.35719 | 14.50.35719.0 | Microsoft Corporation | M&#225;quina 32 bits | False | — |
| VGA | 3.01.05 | ASUSTek Computer Inc. | M&#225;quina 32 bits | False | — |
| AURA lighting effect add-on | 0.0.68 | ASUSTek COMPUTER INC. | M&#225;quina 32 bits | False | 2026-12-21 |
| ASUS AURA VGA Component | 0.0.7.0 | ASUSTek COMPUTER INC.  | M&#225;quina 32 bits | True | — |
| PowerShell 7.6.11.0-x64 | 7.6.11.0 | Microsoft Corporation | M&#225;quina 32 bits | False | — |
| Aplicativo Ita&#250; | 1.0.197 | Banco Ita&#250; | M&#225;quina 32 bits | False | 2026-03-13 |
| ASUS Framework Service | 4.2.6.0 | ASUSTeK Computer Inc. | M&#225;quina 32 bits | False | 2026-12-21 |
| ENE RGB HAL | 1.1.53.0 | Ene Tech. | M&#225;quina 32 bits | True | — |
| Docker Sandboxes | 0.57.0 | Docker Inc | M&#225;quina 32 bits | False | 2026-12-21 |
| ASUS AURA Extension Card HAL | 1.1.0.20 | ASUSTeK COMPUTER INC. | M&#225;quina 32 bits | True | — |
| PHISON HAL | 1.0.9.0 | PHISON Electronics Corp. | M&#225;quina 32 bits | True | — |
| Patriot Viper DRAM RGB | 1.0.9.8 | Patriot Memory | M&#225;quina 32 bits | True | — |
| AURA Service | 3.11.12 | ASUSTeK COMPUTER INC. | M&#225;quina 32 bits | True | 2026-12-21 |
| ASUS AIOFan HAL | 1.4.2.0 | ASUSTek COMPUTER INC. | M&#225;quina 32 bits | True | — |
| Microsoft Visual C++ 2022 X86 Minimum Runtime - 14.50.35719 | 14.50.35719 | Microsoft Corporation | M&#225;quina 32 bits | True | 2026-08-29 |
| AnyDesk MSI | 8.1.0 | AnyDesk Software GmbH | M&#225;quina 32 bits | False | 2024-11-26 |
| Patriot Viper M2 SSD RGB | 1.1.0.3 | Patriot Memory | M&#225;quina 32 bits | True | — |
| GameSDK Service | 1.0.5.0 | ASUSTek COMPUTER INC. | M&#225;quina 32 bits | True | 2022-12-29 |
| Teams Machine-Wide Installer | 1.5.0.8070 | Microsoft Corporation | M&#225;quina 32 bits | False | 2022-12-30 |
| Microsoft Visual C++ 2022 X86 Additional Runtime - 14.50.35719 | 14.50.35719 | Microsoft Corporation | M&#225;quina 32 bits | True | 2026-08-29 |
| Microsoft Visual C++ 2013 x86 Minimum Runtime - 12.0.40664 | 12.0.40664 | Microsoft Corporation | M&#225;quina 32 bits | True | 2022-12-30 |
| Supervise 8.4 | 8.4 | Ragtech | M&#225;quina 32 bits | False | 2022-12-30 |
| Move Transition version 2.8.1 | 2.8.1 | Exeldro | M&#225;quina 32 bits | False | 2023-01-20 |
| TechPowerUp GPU-Z | 2.60.0 | TechPowerUp | M&#225;quina 32 bits | False | 2024-11-26 |
| AURA Service | 3.11.12 | ASUSTeK COMPUTER INC. | M&#225;quina 32 bits | False | — |
| Microsoft Visual C++ v14 Redistributable (x64) - 14.50.35719 | 14.50.35719.0 | Microsoft Corporation | M&#225;quina 32 bits | False | — |
| ASUS Motherboard | 4.04.03 | ASUSTek Computer Inc. | M&#225;quina 32 bits | False | — |
| AURA DRAM Component | 1.1.27 | ASUS | M&#225;quina 32 bits | True | — |
| Universal Holtek RGB DRAM | 1.0.0.7 | PD | M&#225;quina 32 bits | True | — |
| Microsoft .NET Runtime - 6.0.36 (x64) | 6.0.36.34214 | Microsoft Corporation | M&#225;quina 32 bits | False | — |
| Microsoft Visual C++ 2013 Redistributable (x86) - 12.0.40664 | 12.0.40664.0 | Microsoft Corporation | M&#225;quina 32 bits | False | — |
| ASUS Update Helper | 1.3.107.159 | ASUSTeK Computer Inc. | M&#225;quina 32 bits | True | 2026-06-04 |
| Adobe Refresh Manager | 1.824.460.1203 | Adobe Systems Incorporated | M&#225;quina 32 bits | True | 2026-12-20 |
| Microsoft .NET Runtime - 8.0.34 (x64) | 8.0.34.36622 | Microsoft Corporation | M&#225;quina 32 bits | False | — |
| Kingston AURA DRAM Component | 1.1.36 | KINGSTON COMPONENTS INC. | M&#225;quina 32 bits | True | — |
| ASUS Aac_GmAcc HAL | 1.0.12.0 | ASUSTek COMPUTER INC. | M&#225;quina 32 bits | True | — |
| AI Suite 3 | 3.01.10 | ASUSTeK Computer Inc. | M&#225;quina 32 bits | False | — |
| Microsoft Visual C++ 2013 x86 Additional Runtime - 12.0.40664 | 12.0.40664 | Microsoft Corporation | M&#225;quina 32 bits | True | 2022-12-30 |
| WD_BLACK AN1500 | 1.0.14.0 | ENE TECHNOLOGY INC. | M&#225;quina 32 bits | True | — |
| ASUS Ambient HAL | 7.26.0.0 | ASUSTeK COMPUTER INC. | M&#225;quina 32 bits | True | — |
| Microsoft Visual C++ 2010  x86 Redistributable - 10.0.40219 | 10.0.40219 | Microsoft Corporation | M&#225;quina 32 bits | False | 2025-05-06 |
| Realtek Audio Driver | 6.0.9244.1 | Realtek Semiconductor Corp. | M&#225;quina 32 bits | False | 2024-11-26 |
| Aura Wallpaper HTML | 2.1.6.0 | ASUSTek Computer Inc. | M&#225;quina 32 bits | False | — |
| WhatsApp Web | 1.0 | WhatsApp Web | Perfil atual | False | 2025-11-10 |
| Notebook 3.4.0 | 3.4.0 | Zoho Corp | Perfil atual | False | — |
| LogiOptionsPlusWordAddin | 3.10.79.0 | Logitech | Perfil atual | False | — |
| Azure Developer CLI | 1.3.200 | Microsoft Corporation | Perfil atual | False | — |
| Obsidian | 1.10.3 | Obsidian | Perfil atual | False | — |
| LogiOptionsPlusPowerPointAddin | 3.10.79.0 | Logitech | Perfil atual | False | — |
| LogiOptionsPlusExcelAddin | 3.10.79.0 | Logitech | Perfil atual | False | — |
| Discord | 1.0.9255 | Discord Inc. | Perfil atual | False | 2023-26-30 |
| Evernote 10.165.1 | 10.165.1 | Evernote Corporation | Perfil atual | False | — |
| FFmpeg | 7.1 | Gyan | Perfil atual | False | 2024-11-26 |
| Oh My Posh version 24.8.0 | 24.8.0 | Jan De Dobbeleer | Perfil atual | False | 2024-11-26 |
| TRIGGERcmdAgent | 1.0.54 | TRIGGERcmd | Perfil atual | False | 2026-01-12 |
| WhatsApp (Outdated) | 2.2326.10 | WhatsApp | Perfil atual | False | 2023-10-02 |
| yt-dlp | 2024.11.18 | yt-dlp | Perfil atual | False | 2024-11-26 |
| Zoom Workplace | 7.2.5 (51704) | Zoom Communications, Inc. | Perfil atual | False | — |
| Microsoft Visual Studio Code (User) | 1.151.1 | Microsoft Corporation | Perfil atual | False | 2026-12-21 |

### Pacotes Microsoft Store, MSIX e AppX do perfil atual

| Name | Version | Architecture | IsFramework | NonRemovable |
| --- | --- | --- | --- | --- |
| 1527c705-839a-4832-9118-54d4Bd6a0c89 | 10.0.19640.1000 | Neutral | False | True |
| 5319275A.WhatsAppDesktop | 2.2632.100.0 | X64 | False | False |
| A-Volute.28054DF1F58B4 | 3.16.21.0 | X64 | False | False |
| A-Volute.SonicStudio3 | 3.16.21.0 | X64 | False | False |
| AdobeAcrobatReaderCoreApp | 26.0.0.1 | X64 | False | False |
| aimgr | 0.20.61.0 | X64 | False | False |
| aimgr | 0.20.65.0 | X64 | False | False |
| AIToolkit.Inference.Agent | 1.1.0.0 | X64 | False | False |
| AppUp.IntelGraphicsExperience | 1.100.5688.0 | X64 | False | False |
| ASUSAmbientHAL64 | 1.0.0.3 | Neutral | False | False |
| B9ECED6F.ArmouryCrate | 6.7.8.0 | X64 | False | False |
| c5e2524a-ea46-4f67-841f-6a9465d9d515 | 10.0.22621.1 | Neutral | False | True |
| CanonicalGroupLimited.Ubuntu | 2604.1.75.0 | X64 | False | False |
| CanonicalGroupLimited.Ubuntu20.04onWindows | 2004.2022.8.0 | X64 | False | False |
| Clipchamp.Clipchamp | 4.5.10920.0 | X64 | False | False |
| DTSInc.DTSSoundUnbound | 2026.4.0.0 | X64 | False | False |
| E2A4F912-2574-4A75-9BB0-0D023378592B | 10.0.19640.1000 | Neutral | False | True |
| F46D4000-FD22-4DB4-AC8E-4E1DDDE828FE | 10.0.22621.1 | Neutral | False | True |
| Microsoft.549981C3F5F10 | 4.2308.1005.0 | X64 | False | False |
| Microsoft.AAD.BrokerPlugin | 1000.19580.1000.0 | Neutral | False | True |
| Microsoft.AccountsControl | 10.0.22621.1 | Neutral | False | True |
| Microsoft.AsyncTextService | 10.0.22621.1 | Neutral | False | True |
| Microsoft.AV1VideoExtension | 2.0.35.0 | X64 | False | False |
| Microsoft.BingNews | 1.0.2.0 | X64 | False | False |
| Microsoft.BingWeather | 3.2.3.0 | X64 | False | False |
| Microsoft.BioEnrollment | 10.0.19587.1000 | Neutral | False | True |
| Microsoft.CredDialogHost | 10.0.19595.1001 | Neutral | False | True |
| Microsoft.DesktopAppInstaller | 1.30.320.0 | X64 | False | True |
| Microsoft.ECApp | 10.0.22621.3810 | Neutral | False | True |
| Microsoft.Edge.GameAssist | 1.0.4019.0 | X64 | False | False |
| Microsoft.GetHelp | 10.2409.42162.0 | X64 | False | False |
| Microsoft.Getstarted | 1.3.42522.0 | X64 | False | False |
| Microsoft.HEIFImageExtension | 1.2.70.0 | X64 | False | False |
| Microsoft.HEVCVideoExtension | 2.4.171.0 | X64 | False | False |
| Microsoft.LanguageExperiencePacken-US | 22621.135.464.0 | Neutral | False | False |
| Microsoft.LanguageExperiencePackpt-BR | 22621.151.458.0 | Neutral | False | False |
| Microsoft.LockApp | 10.0.22621.3235 | Neutral | False | True |
| Microsoft.M365Companions | 2.2510.22000.0 | X64 | False | False |
| Microsoft.MicrosoftEdge.Stable | 152.0.4191.53 | Neutral | False | False |
| Microsoft.MicrosoftEdgeDevToolsClient | 1000.22621.1.0 | Neutral | False | True |
| Microsoft.MicrosoftOfficeHub | 159.0.4402.78 | Neutral | False | False |
| Microsoft.MicrosoftStickyNotes | 4.0.6104.0 | X64 | False | False |
| Microsoft.MixedReality.Portal | 2000.21051.1282.0 | X64 | False | False |
| Microsoft.NET.Native.Framework.2.1 | 2.1.27427.0 | X64 | True | False |
| Microsoft.NET.Native.Framework.2.1 | 2.1.27427.0 | X86 | True | False |
| Microsoft.NET.Native.Framework.2.2 | 2.2.29512.0 | X64 | True | False |
| Microsoft.NET.Native.Framework.2.2 | 2.2.29512.0 | X86 | True | False |
| Microsoft.NET.Native.Runtime.2.1 | 2.1.26424.0 | X64 | True | False |
| Microsoft.NET.Native.Runtime.2.1 | 2.1.26424.0 | X86 | True | False |
| Microsoft.NET.Native.Runtime.2.2 | 2.2.28604.0 | X64 | True | False |
| Microsoft.NET.Native.Runtime.2.2 | 2.2.28604.0 | X86 | True | False |
| Microsoft.Office.ActionsServer | 16.0.20625.20232 | Neutral | False | False |
| Microsoft.Office.ActionsServer | 16.0.20625.20254 | Neutral | False | False |
| Microsoft.Office.OneNote | 16.14326.22589.0 | X64 | False | False |
| Microsoft.OfficePushNotificationUtility | 16.0.20625.20232 | Neutral | False | False |
| Microsoft.OfficePushNotificationUtility | 16.0.20625.20254 | Neutral | False | False |
| Microsoft.OneDrive.Photos | 26.218.1108.6 | Neutral | False | False |
| Microsoft.OneDriveSync | 26218.1108.6.0 | Neutral | False | False |
| Microsoft.OutlookForWindows | 1.2026.421.500 | X64 | False | False |
| Microsoft.Paint | 11.2605.81.0 | X64 | False | False |
| Microsoft.People | 10.2202.100.0 | X64 | False | False |
| Microsoft.PowerAutomateDesktop | 1.0.2182.0 | X64 | False | False |
| Microsoft.RawImageExtension | 2.5.49.0 | X64 | False | False |
| Microsoft.ScreenSketch | 11.2605.37.0 | X64 | False | False |
| Microsoft.SecHealthUI | 1000.29700.1004.0 | X64 | False | True |
| Microsoft.Services.Store.Engagement | 10.0.23012.0 | X64 | True | False |
| Microsoft.Services.Store.Engagement | 10.0.23012.0 | X86 | True | False |
| Microsoft.SkypeApp | 15.150.3125.0 | X64 | False | False |
| Microsoft.StartExperiencesApp | 1.398.10.0 | X64 | False | False |
| Microsoft.StorePurchaseApp | 22611.1401.2.0 | X64 | False | False |
| Microsoft.Todos | 0.182.9283.0 | X64 | False | False |
| Microsoft.UI.Xaml.2.6 | 2.62112.3002.0 | X64 | True | False |
| Microsoft.UI.Xaml.2.6 | 2.62112.3002.0 | X86 | True | False |
| Microsoft.UI.Xaml.2.7 | 7.2409.9001.0 | X64 | True | False |
| Microsoft.UI.Xaml.2.7 | 7.2409.9001.0 | X86 | True | False |
| Microsoft.UI.Xaml.2.8 | 8.2310.30001.0 | X64 | True | False |
| Microsoft.UI.Xaml.2.8 | 8.2310.30001.0 | X86 | True | False |
| Microsoft.UI.Xaml.2.8 | 8.2501.31001.0 | X64 | True | False |
| Microsoft.UI.Xaml.2.8 | 8.2501.31001.0 | X86 | True | False |
| Microsoft.UI.Xaml.2.8 | 8.2511.26001.0 | X64 | True | False |
| Microsoft.UI.Xaml.CBS | 8.2207.29001.0 | X64 | True | True |
| Microsoft.UI.Xaml.CBS | 8.2303.31001.0 | X64 | True | True |
| Microsoft.UI.Xaml.CBS | 8.2305.16002.0 | X64 | True | True |
| Microsoft.UI.Xaml.CBS | 8.2404.3001.0 | X64 | True | True |
| Microsoft.VCLibs.140.00 | 14.0.30704.0 | X64 | True | False |
| Microsoft.VCLibs.140.00 | 14.0.32530.0 | X64 | True | False |
| Microsoft.VCLibs.140.00 | 14.0.33519.0 | X64 | True | False |
| Microsoft.VCLibs.140.00 | 14.0.33519.0 | X86 | True | False |
| Microsoft.VCLibs.140.00.UWPDesktop | 14.0.32530.0 | X64 | True | False |
| Microsoft.VCLibs.140.00.UWPDesktop | 14.0.33519.0 | X64 | True | False |
| Microsoft.VCLibs.140.00.UWPDesktop | 14.0.33728.0 | X64 | True | False |
| Microsoft.VCLibs.140.00.UWPDesktop | 14.0.33728.0 | X86 | True | False |
| Microsoft.VisualStudioCode | 1.0.151.1 | Neutral | False | False |
| Microsoft.VP9VideoExtensions | 1.2.48.0 | X64 | False | False |
| Microsoft.WebMediaExtensions | 1.2.42.0 | X64 | False | False |
| Microsoft.WebpImageExtension | 1.2.55.0 | X64 | False | False |
| Microsoft.WidgetsPlatformRuntime | 1.6.19.0 | X64 | False | False |
| Microsoft.Win32WebViewHost | 10.0.22621.1 | Neutral | False | True |
| Microsoft.Windows.Apprep.ChxApp | 1000.22621.1.0 | Neutral | False | True |
| Microsoft.Windows.AssignedAccessLockApp | 1000.22621.1.0 | Neutral | False | True |
| Microsoft.Windows.CallingShellApp | 1000.22621.1.0 | Neutral | False | True |
| Microsoft.Windows.CapturePicker | 10.0.19580.1000 | Neutral | False | True |
| Microsoft.Windows.CloudExperienceHost | 10.0.22621.2506 | Neutral | False | True |
| Microsoft.Windows.ContentDeliveryManager | 10.0.22621.2506 | Neutral | False | True |
| Microsoft.Windows.DevHome | 0.2100.858.0 | X64 | False | False |
| Microsoft.Windows.NarratorQuickStart | 10.0.22621.1 | Neutral | False | True |
| Microsoft.Windows.OOBENetworkCaptivePortal | 10.0.21302.1000 | Neutral | False | True |
| Microsoft.Windows.OOBENetworkConnectionFlow | 10.0.21302.1000 | Neutral | False | True |
| Microsoft.Windows.ParentalControls | 1000.22621.1.0 | Neutral | False | True |
| Microsoft.Windows.PeopleExperienceHost | 10.0.22621.1 | Neutral | False | True |
| Microsoft.Windows.Photos | 2608.1401.21.0 | X64 | False | False |
| Microsoft.Windows.PinningConfirmationDialog | 1000.22621.1.0 | Neutral | False | True |
| Microsoft.Windows.PrintQueueActionCenter | 1.0.1.0 | Neutral | False | True |
| Microsoft.Windows.SecureAssessmentBrowser | 10.0.22621.2506 | Neutral | False | True |
| Microsoft.Windows.ShellExperienceHost | 10.0.22621.4249 | Neutral | False | True |
| Microsoft.Windows.StartMenuExperienceHost | 10.0.22621.4249 | Neutral | False | True |
| Microsoft.Windows.XGpuEjectDialog | 10.0.22621.1 | Neutral | False | True |
| Microsoft.WindowsAlarms | 1.1.197.0 | X64 | False | False |
| Microsoft.WindowsAppRuntime.1.2 | 2000.747.1945.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.2 | 2000.777.2143.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.2 | 2000.802.31.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.2 | 2000.802.31.0 | X86 | True | False |
| Microsoft.WindowsAppRuntime.1.3 | 3000.851.1712.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.3 | 3000.882.2207.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.3 | 3000.934.1904.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.3 | 3000.934.1904.0 | X86 | True | False |
| Microsoft.WindowsAppRuntime.1.4 | 4000.1227.1637.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.4 | 4000.1309.2056.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.4 | 4000.1309.2056.0 | X86 | True | False |
| Microsoft.WindowsAppRuntime.1.5 | 5001.159.55.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.5 | 5001.178.1908.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.5 | 5001.214.1843.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.5 | 5001.275.500.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.5 | 5001.311.2039.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.5 | 5001.373.1736.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.5 | 5001.373.1736.0 | X86 | True | False |
| Microsoft.WindowsAppRuntime.1.6 | 6000.373.1641.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.6 | 6000.401.2352.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.6 | 6000.424.1611.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.6 | 6000.457.2140.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.6 | 6000.486.517.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.6 | 6000.519.329.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.6 | 6000.519.329.0 | X86 | True | False |
| Microsoft.WindowsAppRuntime.1.7 | 7000.498.2246.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.7 | 7000.522.1444.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.7 | 7000.617.2103.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.7 | 7000.652.1806.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.7 | 7000.676.1651.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.7 | 7000.744.1258.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.7 | 7000.744.1258.0 | X86 | True | False |
| Microsoft.WindowsAppRuntime.1.7 | 7000.770.750.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.7 | 7000.770.750.0 | X86 | True | False |
| Microsoft.WindowsAppRuntime.1.7 | 7000.785.2325.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.7 | 7000.785.2325.0 | X86 | True | False |
| Microsoft.WindowsAppRuntime.1.8 | 8000.806.2252.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.8 | 8000.836.2153.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.8 | 8000.859.21.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.8 | 8000.946.1701.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.8 | 8000.994.2142.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.1.8 | 8000.994.2142.0 | X86 | True | False |
| Microsoft.WindowsAppRuntime.2 | 2.4.0.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.2 | 2.7.2.0 | X64 | True | False |
| Microsoft.WindowsAppRuntime.2 | 2.7.2.0 | X86 | True | False |
| Microsoft.WindowsAppRuntime.CBS | 4000.1000.1727.0 | X64 | True | True |
| Microsoft.WindowsAppRuntime.CBS | 4000.1027.2341.0 | X64 | True | True |
| Microsoft.WindowsAppRuntime.CBS | 4000.1054.1457.0 | X64 | True | True |
| Microsoft.WindowsAppRuntime.CBS | 4000.1189.418.0 | X64 | True | True |
| Microsoft.WindowsAppRuntime.CBS | 4000.864.1406.0 | X64 | True | True |
| Microsoft.WindowsAppRuntime.CBS | 4000.887.425.0 | X64 | True | True |
| Microsoft.WindowsAppRuntime.CBS.1.6 | 6000.211.1839.0 | X64 | True | True |
| Microsoft.WindowsCalculator | 11.2606.0.0 | X64 | False | False |
| Microsoft.WindowsCamera | 2026.2605.7.0 | X64 | False | False |
| microsoft.windowscommunicationsapps | 16005.14326.22342.0 | X64 | False | False |
| Microsoft.WindowsFeedbackHub | 1.2608.17301.0 | X64 | False | False |
| Microsoft.WindowsMaps | 1.0.65.0 | X64 | False | False |
| Microsoft.WindowsNotepad | 11.2609.11.0 | X64 | False | False |
| Microsoft.WindowsSoundRecorder | 1.1.136.0 | X64 | False | False |
| Microsoft.WindowsStore | 22611.1401.10.0 | X64 | False | False |
| Microsoft.WindowsTerminal | 1.25.3551.0 | X64 | False | False |
| Microsoft.Winget.Source | 2026.1220.247.24 | Neutral | False | False |
| Microsoft.Xbox.TCUI | 1.24.10001.0 | X64 | False | False |
| Microsoft.XboxGameCallableUI | 1000.22621.1.0 | Neutral | False | True |
| Microsoft.XboxGameOverlay | 1.54.4001.0 | X64 | False | False |
| Microsoft.XboxGamingOverlay | 7.326.8061.0 | X64 | False | False |
| Microsoft.XboxIdentityProvider | 12.130.16001.0 | X64 | False | False |
| Microsoft.XboxSpeechToTextOverlay | 1.21.13002.0 | X64 | False | False |
| Microsoft.YourPhone | 1.25072.81.0 | X64 | False | False |
| Microsoft.ZuneMusic | 11.2606.19.0 | X64 | False | False |
| Microsoft.ZuneVideo | 10.26061.10051.0 | X64 | False | False |
| MicrosoftCorporationII.WinAppRuntime.Main.1.5 | 5001.373.1736.0 | X64 | False | False |
| MicrosoftCorporationII.WinAppRuntime.Singleton | 8002.7.2.0 | X64 | False | False |
| MicrosoftCorporationII.WindowsSubsystemForLinux | 3.0.5.0 | X64 | False | False |
| MicrosoftWindows.Client.CBS | 1000.22700.1041.0 | X64 | False | True |
| MicrosoftWindows.Client.Core | 1000.22700.1011.0 | X64 | False | True |
| MicrosoftWindows.Client.FileExp | 1000.22700.1000.0 | X64 | False | True |
| MicrosoftWindows.Client.WebExperience | 526.28801.60.0 | X64 | False | False |
| MicrosoftWindows.CrossDevice | 1.25072.59.0 | X64 | False | False |
| MicrosoftWindows.LKG.AccountsService | 1000.22621.4317.0 | X64 | False | True |
| MicrosoftWindows.LKG.DesktopSpotlight | 1000.22621.4317.0 | X64 | False | True |
| MicrosoftWindows.LKG.IrisService | 1000.22621.4317.0 | X64 | False | True |
| MicrosoftWindows.LKG.TwinSxS | 1000.22621.4317.0 | X64 | False | True |
| MicrosoftWindows.UndockedDevKit | 10.0.22621.1 | Neutral | False | True |
| MSTeams | 26334.1708.5530.6563 | X64 | False | False |
| NcsiUwpApp | 1000.22621.1.0 | Neutral | False | True |
| NearbyShare | 1.0.2757.0 | X64 | False | False |
| NVIDIACorp.NVIDIAControlPanel | 8.1.969.0 | X64 | False | False |
| PythonSoftwareFoundation.Python.3.11 | 3.11.2544.0 | X64 | False | False |
| ReaderNotificationClient | 1.0.4.0 | X86 | False | False |
| RealtekSemiconductorCorp.RealtekAudioControl | 1.29.256.0 | X64 | False | False |
| TelegramMessengerLLP.TelegramDesktop | 7.1.3.0 | X64 | False | False |
| web.whatsapp.com-4DFCD4DE | 1.0.0.2 | Neutral | False | False |
| Windows.CBSPreview | 10.0.19580.1000 | Neutral | False | True |
| windows.immersivecontrolpanel | 10.0.6.1000 | Neutral | False | True |
| Windows.PrintDialog | 6.2.2.0 | Neutral | False | True |

### Recursos opcionais habilitados

| Name | Caption |
| --- | --- |
| Containers-DisposableClientVM | &#193;rea Restrita do Windows |
| MediaPlayback | Recursos de M&#237;dia |
| Microsoft-Hyper-V | Plataforma Hyper-V |
| Microsoft-Hyper-V-All | Hyper-V |
| Microsoft-Hyper-V-Hypervisor | Hipervisor do Hyper-V |
| Microsoft-Hyper-V-Management-Clients | Ferramentas de Gerenciamento de GUI do Hyper-V |
| Microsoft-Hyper-V-Management-PowerShell | M&#243;dulo do Hyper-V para Windows PowerShell |
| Microsoft-Hyper-V-Services | Servi&#231;os do Hyper-V |
| Microsoft-Hyper-V-Tools-All | Ferramentas de Gerenciamento do Hyper-V |
| Microsoft-Windows-Subsystem-Linux | Subsistema do Windows para Linux |
| MicrosoftWindowsPowerShellV2 | Mecanismo Windows PowerShell 2.0 |
| MicrosoftWindowsPowerShellV2Root | Windows PowerShell 3.0 |
| MSRDC-Infrastructure | Suporte de API para Compacta&#231;&#227;o Diferencial Remota |
| NetFx3 | .NET Framework 3.5 (inclui .NET 2.0 e 3.0) |
| NetFx4-AdvSrvs | .NET Framework 4.8 Advanced Services |
| Printing-Foundation-Features | Servi&#231;os de Impress&#227;o e Documentos |
| Printing-Foundation-InternetPrinting-Client | Cliente de Impress&#227;o via Internet |
| Printing-PrintToPDFServices-Features | Impress&#227;o da Microsoft em PDF |
| SearchEngine-Client-Package | Windows Search |
| SmbDirect | SMB Direct |
| VirtualMachinePlatform | Plataforma de M&#225;quina Virtual |
| WCF-Services45 | Servi&#231;os WCF |
| WCF-TCP-PortSharing45 | Compartilhamento de Portas TCP |
| WindowsMediaPlayer | Vers&#227;o Pr&#233;via do Windows Media Player (Aplicativo) |
| WorkFolders-Client | Cliente de Pastas de Trabalho |

### Ferramentas encontradas no PATH

| Name | Version | Origem |
| --- | --- | --- |
| winget.exe | 0.0.0.0 | %LOCALAPPDATA%\Microsoft\WindowsApps\winget.exe |
| git.exe | 2.47.1.1 | %ProgramFiles%\Git\cmd\git.exe |
| code.cmd | 0.0.0.0 | %LOCALAPPDATA%\Programs\Microsoft VS Code\bin\code.cmd |
| code | 0.0.0.0 | %LOCALAPPDATA%\Programs\Microsoft VS Code\bin\code |
| docker.exe | 0.0.0.0 | %ProgramFiles%\Docker\Docker\resources\bin\docker.exe |
| docker | 0.0.0.0 | %ProgramFiles%\Docker\Docker\resources\bin\docker |
| wsl.exe | 10.0.22621.3672 | Fora das pastas padr&#227;o (caminho omitido) |
| wsl.exe | 5.0.1.1 | %ProgramFiles%\WSL\wsl.exe |
| wsl.exe | 0.0.0.0 | %LOCALAPPDATA%\Microsoft\WindowsApps\wsl.exe |
| ssh.exe | 9.5.2.1 | Fora das pastas padr&#227;o (caminho omitido) |
| pwsh.exe | 7.6.11.0 | %ProgramFiles%\PowerShell\7\pwsh.exe |
| powershell.exe | 10.0.22621.3085 | Fora das pastas padr&#227;o (caminho omitido) |
| azd.exe | 1.3.200.0 | %LOCALAPPDATA%\Programs\Azure Dev CLI\azd.exe |
| kubectl.exe | 0.0.0.0 | %ProgramFiles%\Docker\Docker\resources\bin\kubectl.exe |
| dotnet.exe | 8.0.3426.52217 | %ProgramFiles%\dotnet\dotnet.exe |
| python.exe | 0.0.0.0 | %LOCALAPPDATA%\Microsoft\WindowsApps\python.exe |
| pip.exe | 0.0.0.0 | %LOCALAPPDATA%\Microsoft\WindowsApps\pip.exe |
| ffmpeg.exe | 0.0.0.0 | %LOCALAPPDATA%\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-7.1-full_build\bin\ffmpeg.exe |

### Ferramentas e portáteis em pastas conhecidas

| Origem | Item | Vers&#227;o |
| --- | --- | --- |
| %LOCALAPPDATA%\Programs | Azure Dev CLI | — |
| %LOCALAPPDATA%\Programs | Common | — |
| %LOCALAPPDATA%\Programs | Evernote | — |
| %LOCALAPPDATA%\Programs | Microsoft VS Code | — |
| %LOCALAPPDATA%\Programs | Notebook | — |
| %LOCALAPPDATA%\Programs | Obsidian | — |
| %LOCALAPPDATA%\Programs | oh-my-posh | — |
| %LOCALAPPDATA%\Microsoft\WinGet\Packages | Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe | — |
| %LOCALAPPDATA%\Microsoft\WinGet\Packages | yt-dlp.yt-dlp_Microsoft.Winget.Source_8wekyb3d8bbwe | — |

### Extensões do VS Code no perfil atual

| Editor | Extens&#227;o | Vers&#227;o |
| --- | --- | --- |
| VS Code | 1tontech.angular-material | 0.13.0 |
| VS Code | ahmadalli.vscode-nginx-conf | 0.3.5 |
| VS Code | alexcvzz.vscode-sqlite | 0.14.1 |
| VS Code | alexiv.vscode-angular2-files | 1.6.4 |
| VS Code | angular.ng-template | 21.0.0 |
| VS Code | bianxianyang.htmlplay | 0.0.10 |
| VS Code | bierner.markdown-preview-github-styles | 2.2.0 |
| VS Code | budparr.language-hugo-vscode | 1.3.1 |
| VS Code | charliermarsh.ruff | 2026.102.0-win32-x64 |
| VS Code | christian-kohler.path-intellisense | 2.10.0 |
| VS Code | cyrilletuzi.angular-schematics | 7.0.0 |
| VS Code | davidanson.vscode-markdownlint | 0.63.1 |
| VS Code | dbaeumer.vscode-eslint | 3.0.16 |
| VS Code | docker.docker | 0.19.2-win32-x64 |
| VS Code | dotjoshjohnson.xml | 2.5.1 |
| VS Code | eamodio.gitlens | 19.8.0 |
| VS Code | ecmel.vscode-html-css | 2.1.0 |
| VS Code | editorconfig.editorconfig | 0.18.2 |
| VS Code | eriklynd.json-tools | 1.0.2 |
| VS Code | esbenp.prettier-vscode | 9.10.4 |
| VS Code | formulahendry.auto-close-tag | 0.5.14 |
| VS Code | formulahendry.auto-rename-tag | 0.1.10 |
| VS Code | formulahendry.code-runner | 0.12.2 |
| VS Code | foxundermoon.shell-format | 7.2.8 |
| VS Code | george-alisson.html-preview-vscode | 0.2.5 |
| VS Code | github.remotehub | 0.66.0 |
| VS Code | github.vscode-github-actions | 0.32.3 |
| VS Code | golang.go | 0.60.0 |
| VS Code | gregorbiswanger.json2ts | 0.0.6 |
| VS Code | gruntfuggly.todo-tree | 0.0.224 |
| VS Code | gruntfuggly.todo-tree | 0.0.226 |
| VS Code | hashicorp.terraform | 2.40.1-win32-x64 |
| VS Code | hbenl.vscode-test-explorer | 2.22.1 |
| VS Code | humao.rest-client | 0.25.1 |
| VS Code | infinity1207.angular2-switcher | 0.4.0 |
| VS Code | john-crowson.angular-file-changer | 0.0.4 |
| VS Code | johnpapa.angular2 | 13.0.0 |
| VS Code | littlefoxteam.vscode-python-test-adapter | 0.8.2 |
| VS Code | liximomo.remotefs | 0.0.16 |
| VS Code | loiane.angular-extension-pack | 1.1.0 |
| VS Code | mads-hartmann.bash-ide-vscode | 1.43.2 |
| VS Code | mechatroner.rainbow-csv | 3.24.1 |
| VS Code | ms-azure-devops.azure-pipelines | 1.261.1 |
| VS Code | ms-azuretools.azure-dev | 0.10.0 |
| VS Code | ms-azuretools.vscode-azure-github-copilot | 1.0.256 |
| VS Code | ms-azuretools.vscode-azure-mcp-server | 3.0.53-win32-x64 |
| VS Code | ms-azuretools.vscode-azureappservice | 0.27.0 |
| VS Code | ms-azuretools.vscode-azurecontainerapps | 0.13.0 |
| VS Code | ms-azuretools.vscode-azurefunctions | 1.23.0 |
| VS Code | ms-azuretools.vscode-azureresourcegroups | 0.14.0 |
| VS Code | ms-azuretools.vscode-azurestaticwebapps | 0.13.4 |
| VS Code | ms-azuretools.vscode-azurestorage | 0.17.2 |
| VS Code | ms-azuretools.vscode-azurevirtualmachines | 0.6.11 |
| VS Code | ms-azuretools.vscode-containers | 2.5.3 |
| VS Code | ms-azuretools.vscode-cosmosdb | 0.38.3 |
| VS Code | ms-azuretools.vscode-docker | 2.0.0 |
| VS Code | ms-dotnettools.csdevkit | 11.12.10-win32-x64 |
| VS Code | ms-dotnettools.csharp | 11.10.7-win32-x64 |
| VS Code | ms-dotnettools.vscode-dotnet-runtime | 3.2.0 |
| VS Code | ms-mssql.data-workspace-vscode | 0.8.1 |
| VS Code | ms-mssql.mssql | 1.48.1 |
| VS Code | ms-mssql.sql-database-projects-vscode | 1.9.1 |
| VS Code | ms-playwright.playwright | 1.1.19 |
| VS Code | ms-python.black-formatter | 2026.9.13491007 |
| VS Code | ms-python.debugpy | 2026.7.13511011-win32-x64 |
| VS Code | ms-python.python | 2026.15.2026121701-win32-x64 |
| VS Code | ms-python.vscode-pylance | 2026.4.103 |
| VS Code | ms-python.vscode-python-envs | 1.47.2026121601-win32-x64 |
| VS Code | ms-vscode-remote.remote-containers | 0.493.0 |
| VS Code | ms-vscode-remote.remote-ssh | 0.128.0 |
| VS Code | ms-vscode-remote.remote-ssh-edit | 0.87.0 |
| VS Code | ms-vscode-remote.remote-wsl | 1.104.7 |
| VS Code | ms-vscode-remote.vscode-remote-extensionpack | 0.26.0 |
| VS Code | ms-vscode.azure-repos | 0.40.0 |
| VS Code | ms-vscode.azurecli | 0.6.0 |
| VS Code | ms-vscode.powershell | 2025.4.0 |
| VS Code | ms-vscode.remote-explorer | 0.5.0 |
| VS Code | ms-vscode.remote-repositories | 0.44.0 |
| VS Code | ms-vscode.remote-server | 1.5.4 |
| VS Code | ms-vscode.test-adapter-converter | 0.2.1 |
| VS Code | ms-vscode.vscode-chat-customizations-evaluations | 1.0.9 |
| VS Code | ms-vscode.vscode-node-azure-pack | 1.8.2 |
| VS Code | ms-vsliveshare.vsliveshare | 1.1.122 |
| VS Code | ms-windows-ai-studio.windows-ai-studio | 1.6.26-win32-x64 |
| VS Code | natizyskunk.sftp | 1.16.4 |
| VS Code | njpwerner.autodocstring | 0.6.1 |
| VS Code | obenjiro.arrr | 0.1.3 |
| VS Code | quicktype.quicktype | 12.0.46 |
| VS Code | rctay.karma-problem-matcher | 1.0.1 |
| VS Code | redhat.ansible | 26.12.0 |
| VS Code | redhat.vscode-yaml | 2.0.0 |
| VS Code | remisa.shellman | 7.0.0 |
| VS Code | rogalmic.bash-debug | 0.3.9 |
| VS Code | rpinski.shebang-snippets | 1.1.0 |
| VS Code | rusnasonov.vscode-hugo | 0.24.0 |
| VS Code | sadeghpm.sql-snippets | 0.0.4 |
| VS Code | segerdekort.angular-cli | 0.0.19 |
| VS Code | shanoor.vscode-nginx | 0.6.0 |
| VS Code | shynet.vscode-taskkill | 0.0.65 |
| VS Code | simontest.simontest | 1.9.10 |
| VS Code | steoates.autoimport | 1.5.4 |
| VS Code | stringham.move-ts | 1.12.0 |
| VS Code | tamasfe.even-better-toml | 0.21.2 |
| VS Code | timonwong.shellcheck | 0.49.1-win32-x64 |
| VS Code | tomoki1207.pdf | 1.2.2 |
| VS Code | visualstudioexptteam.intellicode-api-usage-examples | 0.2.9 |
| VS Code | vivaxy.vscode-conventional-commits | 1.31.0 |
| VS Code | vscode-icons-team.vscode-icons | 13.0.0 |
| VS Code | yzhang.markdown-all-in-one | 3.6.3 |

### Distribuições WSL registradas (sem iniciá-las)

| DistributionName | Version |
| --- | --- |
| docker-desktop | 2 |
| Ubuntu | 2 |

### Complemento da coleta

Esta seção cobre as fontes que não constavam da primeira passagem. A coleta foi feita no perfil do usuário, sem elevação. A máquina tem **apenas um perfil de usuário** (além de `Public`), portanto não há AppX nem aplicativos de outros usuários a inventariar.

#### Catálogo winget (base para reinstalação)

`winget export` reconheceu **62 pacotes** (61 do `winget` e 1 do `msstore`). O arquivo `artifacts/inventario-windows-2026-12-26/extra/winget-export.json` (arquivo local, não versionado) pode ser usado na VM com `winget import -i winget-export.json` **depois de remover o que não quiser instalar**. A listagem completa de `winget list` (incluindo itens sem origem, como PWAs e componentes do sistema) está em `extra/winget-list.txt` na mesma pasta local.

Pacotes reconhecidos: 7zip.7zip, AgileBits.1Password, Canonical.Ubuntu, CodecGuide.K-LiteCodecPack.Full, Discord.Discord, Docker.DockerDesktop, Docker.sbx, Evernote.Evernote, Git.Git, Google.Chrome, Google.QuickShare, Greenshot.Greenshot, Gyan.FFmpeg, JanDeDobbeleer.OhMyPosh, LedgerHQ.LedgerLive, Logitech.GHUB, Logitech.OptionsPlus, Microsoft.365CompanionApps, Microsoft.365Copilot, Microsoft.AppInstaller, Microsoft.Azd, Microsoft.DotNet.Native.Runtime, Microsoft.DotNet.Runtime.6, Microsoft.DotNet.Runtime.8, Microsoft.Edge, Microsoft.OneDrive, Microsoft.Outlook, Microsoft.PowerShell, Microsoft.Teams, Microsoft.Teams.Classic, Microsoft.UI.Xaml.2.6/2.7/2.8, Microsoft.VCLibs.14, Microsoft.VCLibs.Desktop.14, Microsoft.VCRedist (2010, 2013 e 2015+, x86/x64), Microsoft.VisualStudioCode, Microsoft.VSTOR, Microsoft.WindowsAppRuntime (1.2 a 1.8 e 2), Microsoft.WindowsTerminal, Microsoft.WSL, Nvidia.PhysX, Obsidian.Obsidian, OBSProject.OBSStudio, TechPowerUp.GPU-Z, XPDP273C0XHQH2 (msstore), yt-dlp.yt-dlp, Zoho.Mail, Zoho.Notebook, Zoom.Zoom.EXE.

Itens sem origem winget (PWAs instalados pelo navegador) não são exportados; reinstale-os pelo navegador.

#### Programas em Program Files sem entrada de desinstalação

Pastas de terceiros presentes em `Program Files` sem correspondência no registro de desinstalação (as demais são componentes do Windows):

| Pasta | Observação |
| --- | --- |
| C:\Program Files\Intelbras Camera | Cliente de câmeras Intelbras (portátil/instalação parcial) |
| C:\Program Files\Intelbras NVR 1000 | Cliente do NVR Intelbras |
| C:\Program Files\webrec | Componente de gravação web (provavelmente ligado ao Intelbras) |
| C:\Program Files\Microsoft Office 15 | Resíduo de Office 2013/Click-to-Run |
| C:\Program Files (x86)\AnyDeskMSI | AnyDesk (instalação MSI) |
| C:\Program Files (x86)\LightingService | Serviço de iluminação ASUS Aura (somente host físico) |
| C:\Program Files (x86)\Teams Installer | Instalador do Teams clássico |

#### Ambientes de linguagem e ferramentas de linha de comando

| Item | Estado |
| --- | --- |
| PowerShell | 7.6.11; módulos de usuário: oh-my-posh, posh-git, Terminal-Icons, Microsoft.PowerToys.Configure |
| Python | 3.11.9 da Microsoft Store (`PythonSoftwareFoundation.Python.3.11`); `pip list` não retornou pacotes |
| `py` launcher, `uv`, `pipx`, `node`/`npm` | Não encontrados no PATH do Windows |
| .NET | Somente runtimes (Microsoft.NETCore.App 6.0.36 e 8.0.34); **nenhum SDK** e, portanto, nenhuma ferramenta global `dotnet tool` |
| Chocolatey / Scoop | Não instalados |

#### Perfis do VS Code

Além do perfil padrão (109 extensões listadas acima), existem 6 perfis. As listas abaixo são de IDs do Marketplace; os perfis podem ser exportados no VS Code em **Perfis → Exportar** ou sincronizados pelo Settings Sync.

| Perfil | Qtde. | Extensões |
| --- | --- | --- |
| dotnet | 33 | charliermarsh.ruff, dotjoshjohnson.xml, eamodio.gitlens, editorconfig.editorconfig, foxundermoon.shell-format, github.copilot-chat, github.vscode-github-actions, gruntfuggly.todo-tree, hbenl.vscode-test-explorer, mads-hartmann.bash-ide-vscode, ms-azure-devops.azure-pipelines, ms-azuretools.vscode-azure-github-copilot, ms-azuretools.vscode-azure-mcp-server, ms-azuretools.vscode-azureresourcegroups, ms-azuretools.vscode-containers, ms-azuretools.vscode-docker, ms-dotnettools.csdevkit, ms-dotnettools.csharp, ms-dotnettools.vscode-dotnet-runtime, ms-mssql.mssql, ms-playwright.playwright, ms-python.debugpy, ms-python.python, ms-python.vscode-python-envs, ms-vscode-remote.remote-containers, ms-vscode.powershell, ms-vscode.test-adapter-converter, redhat.vscode-yaml, shynet.vscode-taskkill, tamasfe.even-better-toml, timonwong.shellcheck, vivaxy.vscode-conventional-commits, vscode-icons-team.vscode-icons |
| devops | 77 | ahmadalli.vscode-nginx-conf, alexcvzz.vscode-sqlite, bianxianyang.htmlplay, bierner.markdown-preview-github-styles, charliermarsh.ruff, davidanson.vscode-markdownlint, docker.docker, dotjoshjohnson.xml, eamodio.gitlens, ecmel.vscode-html-css, eriklynd.json-tools, formulahendry.code-runner, foxundermoon.shell-format, george-alisson.html-preview-vscode, github.copilot-chat, github.remotehub, github.vscode-github-actions, gregorbiswanger.json2ts, gruntfuggly.todo-tree, hashicorp.terraform, liximomo.remotefs, mads-hartmann.bash-ide-vscode, mechatroner.rainbow-csv, ms-azure-devops.azure-pipelines, ms-azuretools.azure-dev, ms-azuretools.vscode-azure-github-copilot, ms-azuretools.vscode-azure-mcp-server, ms-azuretools.vscode-azureappservice, ms-azuretools.vscode-azurecontainerapps, ms-azuretools.vscode-azurefunctions, ms-azuretools.vscode-azureresourcegroups, ms-azuretools.vscode-azurestaticwebapps, ms-azuretools.vscode-azurestorage, ms-azuretools.vscode-azurevirtualmachines, ms-azuretools.vscode-containers, ms-azuretools.vscode-cosmosdb, ms-azuretools.vscode-docker, ms-dotnettools.vscode-dotnet-runtime, ms-mssql.data-workspace-vscode, ms-mssql.mssql, ms-mssql.sql-database-projects-vscode, ms-python.black-formatter, ms-python.debugpy, ms-python.python, ms-python.vscode-pylance, ms-python.vscode-python-envs, ms-vscode-remote.remote-containers, ms-vscode-remote.remote-ssh, ms-vscode-remote.remote-ssh-edit, ms-vscode-remote.remote-wsl, ms-vscode-remote.vscode-remote-extensionpack, ms-vscode.azure-repos, ms-vscode.azurecli, ms-vscode.powershell, ms-vscode.remote-explorer, ms-vscode.remote-repositories, ms-vscode.remote-server, ms-vscode.vscode-chat-customizations-evaluations, ms-vscode.vscode-node-azure-pack, ms-vsliveshare.vsliveshare, ms-windows-ai-studio.windows-ai-studio, natizyskunk.sftp, njpwerner.autodocstring, redhat.ansible, redhat.vscode-yaml, remisa.shellman, rogalmic.bash-debug, rpinski.shebang-snippets, sadeghpm.sql-snippets, shanoor.vscode-nginx, shynet.vscode-taskkill, tamasfe.even-better-toml, timonwong.shellcheck, tomoki1207.pdf, vivaxy.vscode-conventional-commits, vscode-icons-team.vscode-icons, yzhang.markdown-all-in-one |
| angular | 35 | 1tontech.angular-material, alexiv.vscode-angular2-files, angular.ng-template, christian-kohler.path-intellisense, cyrilletuzi.angular-schematics, dbaeumer.vscode-eslint, eamodio.gitlens, editorconfig.editorconfig, esbenp.prettier-vscode, formulahendry.auto-close-tag, formulahendry.auto-rename-tag, gruntfuggly.todo-tree, infinity1207.angular2-switcher, john-crowson.angular-file-changer, johnpapa.angular2, loiane.angular-extension-pack, ms-azuretools.vscode-docker, ms-vscode-remote.remote-containers, ms-vscode-remote.remote-ssh, ms-vscode-remote.remote-ssh-edit, ms-vscode-remote.remote-wsl, ms-vscode-remote.vscode-remote-extensionpack, ms-vscode.powershell, ms-vscode.remote-explorer, ms-vscode.remote-server, ms-vsliveshare.vsliveshare, obenjiro.arrr, quicktype.quicktype, rctay.karma-problem-matcher, segerdekort.angular-cli, simontest.simontest, steoates.autoimport, stringham.move-ts, visualstudioexptteam.intellicode-api-usage-examples, vscode-icons-team.vscode-icons |
| hugo | 49 | bierner.markdown-preview-github-styles, budparr.language-hugo-vscode, davidanson.vscode-markdownlint, dotjoshjohnson.xml, eamodio.gitlens, editorconfig.editorconfig, foxundermoon.shell-format, github.vscode-github-actions, golang.go, gruntfuggly.todo-tree, hbenl.vscode-test-explorer, humao.rest-client, littlefoxteam.vscode-python-test-adapter, mads-hartmann.bash-ide-vscode, mechatroner.rainbow-csv, ms-azure-devops.azure-pipelines, ms-azuretools.vscode-azure-github-copilot, ms-azuretools.vscode-azure-mcp-server, ms-azuretools.vscode-azureresourcegroups, ms-azuretools.vscode-containers, ms-azuretools.vscode-docker, ms-dotnettools.csdevkit, ms-dotnettools.csharp, ms-dotnettools.vscode-dotnet-runtime, ms-playwright.playwright, ms-python.debugpy, ms-python.python, ms-python.vscode-pylance, ms-python.vscode-python-envs, ms-vscode-remote.remote-containers, ms-vscode-remote.remote-ssh, ms-vscode-remote.remote-ssh-edit, ms-vscode-remote.remote-wsl, ms-vscode-remote.vscode-remote-extensionpack, ms-vscode.powershell, ms-vscode.remote-explorer, ms-vscode.remote-server, ms-vscode.test-adapter-converter, ms-vscode.vscode-chat-customizations-evaluations, ms-windows-ai-studio.windows-ai-studio, redhat.vscode-yaml, rusnasonov.vscode-hugo, shanoor.vscode-nginx, shynet.vscode-taskkill, tamasfe.even-better-toml, timonwong.shellcheck, vivaxy.vscode-conventional-commits, vscode-icons-team.vscode-icons, yzhang.markdown-all-in-one |
| python UV | 12 | charliermarsh.ruff, eamodio.gitlens, humao.rest-client, ms-python.black-formatter, ms-python.debugpy, ms-python.python, ms-python.vscode-pylance, ms-python.vscode-python-envs, ms-vscode-remote.remote-containers, ms-vscode.powershell, redhat.vscode-yaml, vscode-icons-team.vscode-icons |
| Agents | — | Perfil sem lista própria de extensões (usa as do perfil padrão) |

VS Code Insiders, Cursor e Windsurf não estão instalados.

#### WSL, Docker e máquinas virtuais (discos a preservar)

**O conteúdo interno do WSL e do Docker não pôde ser listado.** O WSL2 não inicia nesta máquina: `wsl -d Ubuntu` falhou com `HCS_E_HYPERV_NOT_INSTALLED` porque a virtualização está desativada no firmware (o mesmo motivo de `VirtualizationFirmwareEnabled=False`). Pelo mesmo motivo, o Docker Desktop não sobe e não é possível listar imagens, contêineres ou volumes. Ativar VT-x na BIOS só para inventariar alteraria o firmware; por isso a lista de pacotes não foi gerada. A alternativa segura é **copiar os discos virtuais abaixo**, que guardam todo o conteúdo:

| Item | Arquivo | Tamanho |
| --- | --- | --- |
| WSL Ubuntu (pacotes, `/home`, configurações) | %LOCALAPPDATA%\Packages\CanonicalGroupLimited.Ubuntu_79rhkp1fndgsc\LocalState\ext4.vhdx | 38,01 GB |
| Docker Desktop: imagens, contêineres e volumes | %LOCALAPPDATA%\Docker\wsl\disk\docker_data.vhdx | 41,04 GB |
| Docker Desktop: distribuição interna | %LOCALAPPDATA%\Docker\wsl\main\ext4.vhdx | 0,10 GB (recriada pelo Docker; não precisa de backup) |
| VM Hyper-V RedHat 8 | D:\Hyper-v\RedHat 8\Virtual Hard Disks\RedHat 8.vhdx | 24,25 GB |
| VM Hyper-V Windows Server 2019 Eval | D:\Hyper-v\Windows Server 2019 Eval\Virtual Hard Disks\Windows Server 2019 Eval.vhdx | 10,16 GB |

> **Adendo — WSL2 não será usado na VM Windows 11.** A VM Windows 11 no Proxmox é uma máquina virtualizada e **não terá WSL2**, o que evita depender de virtualização aninhada. Consequências:
>
> - Não instale na VM os pacotes `Microsoft.WSL`, `Canonical.Ubuntu`, `Docker.DockerDesktop` e `Docker.sbx`; remova-os do `winget-export.json` antes do `winget import`. O Docker Desktop no Windows depende do WSL2 ou do Hyper-V e também não será usado na VM.
> - Remova também as extensões do VS Code que só servem ao WSL, como `ms-vscode-remote.remote-wsl`.
> - O conteúdo do Ubuntu WSL e do Docker deve ser **preservado apenas como backup** ou ser migrado para uma VM Linux ou um contêiner LXC no Proxmox. Nesse caso, a VM Windows acessa o ambiente por SSH (VS Code Remote-SSH) ou por um `DOCKER_HOST` remoto.

Como usar depois:

- **Ubuntu WSL:** guarde o `ext4.vhdx` como backup. Para recuperar arquivos, anexe-o a uma VM Linux no Proxmox (`qm importdisk <vmid> ext4.vhdx <storage>`) e monte a partição ext4. Esse disco não é um sistema inicializável. Para listar os pacotes ainda nesta máquina, ative VT-x temporariamente e rode `wsl -d Ubuntu -- apt-mark showmanual`.
- **Docker:** o `docker_data.vhdx` só é útil para o mesmo Docker Desktop e não será usado na VM Windows. Recrie as imagens a partir dos Dockerfiles ou registries em uma VM Linux ou LXC no Proxmox. Antes de formatar, exporte os volumes importantes com a virtualização ativa (`docker run --rm -v <vol>:/v -v %CD%:/b alpine tar czf /b/<vol>.tgz -C /v .`).
- **VMs Hyper-V:** os `.vhdx` podem ser convertidos para o Proxmox com `qm importdisk <vmid> <arquivo>.vhdx <storage>`. A VM de avaliação do Windows Server provavelmente pode ser descartada.

### Limites do inventário

- **Pacotes da Ubuntu WSL e imagens/contêineres/volumes Docker:** não listados porque o WSL2 não inicia com a virtualização desativada no firmware. O conteúdo está nos `.vhdx` da seção [WSL, Docker e máquinas virtuais](#wsl-docker-e-máquinas-virtuais-discos-a-preservar).
- **Executáveis soltos** em pastas de dados não são varridos; foram verificados `Program Files`, `%LOCALAPPDATA%\Programs`, pacotes winget, PATH e as raízes de `C:\` e `D:\`.
- **Configurações internas dos programas** (preferências, licenças, contas) não são exportadas; use os mecanismos de sincronização de cada aplicativo.
