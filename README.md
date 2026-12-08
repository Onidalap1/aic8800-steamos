# Wifi6_install_bt.exe → Linux / SteamOS

## O que o instalador é
NSIS (extraível com `7z x`). Contém drivers Windows (`aicusbwifi.sys`, `aicloadfw.sys`) para adaptadores
**AICSemi AIC8800 / AIC8800D80** (USB Wi-Fi 6 + Bluetooth), vendidos como Tenda, TP-Link, UGREEN, Mercusys etc.

- Modo "pendrive/CD": `1111:1111` → mode-switch → `a69c:8d80` (carrega firmware, `aicloadfw`) → `a69c:8d81` / `368b:8d81` (Wi-Fi, `aicusbwifi`).
- IDs no INF: a69c:{8801,88dc,88dd,88de,8d81,8d83}, 368b:{88df,8d81,8d83-8d88}, 2604:{0013-0020}, 2357:{0147,014b,014e,014f}.
- `tool/`: `AicWifiService.exe` (serviço que ejeta o "CD"), `devcon.exe`, `Phys.exe` (utilitários Windows, sem equivalente necessário no Linux — substituídos por `usb_modeswitch` + udev).

## Port
Não é preciso reescrever: já existe driver Linux GPL para esse chip (fonte vendor Tenda U11).
Usei https://github.com/shenmintao/aic8800d80 (cobre 368b:8d81, 2604, 2357; Wi-Fi + Bluetooth via `btusb`).
`install-steamos.sh` automatiza: destravar rootfs → pacman-key → headers do kernel neptune → DKMS.

## Limitações
- Não testei com o hardware (não há USB aqui). Teste e me mande `dmesg | grep -i aic`.
- SteamOS reverte `/usr` em cada atualização: rode o script de novo depois de atualizar.
- Se aparecer `chip_mcu_id=1`, use `sudo ./install-steamos.sh legacy-mcu1`.
- Secure Boot ativo exige assinar módulos (MOK); o Steam Deck normalmente não usa.

## Análise com REA (https://github.com/morluto/rea, `npx rea-agents inspect-pe-imports` / `inspect-artifact`)
- `aicloadfw.Sys` (x64, PE/WDF): só importa `ntoskrnl` + `WDFLDR`; sem imports USB/NDIS diretos → é um *loader* WDF que envia firmware
  ao chip por pipes USB (strings: `fw_patch_table_upload`, `rwnx_plat_patch_load_8800dc`, `aicwf_dpd_calib_8800dc`, `system_config_8800dc`).
  O equivalente Linux é o módulo `aic_load_fw` do driver usado.
- `Usb_Driver.dll`/`AicWifiService.exe`: usam `SetupDi*`, `GetLogicalDrives`/`GetDriveType` + `DeviceIoControl` → apenas **ejetam o drive de CD virtual**
  para o adaptador migrar de modo. No Linux isso é o `eject` do udev (`aic.rules`) / `usb_modeswitch` — nenhuma lógica proprietária a portar.
- Conclusão: engenharia reversa profunda (Ghidra/Hopper no `.sys`) não é necessária; não foi feita (não há Ghidra/Hopper instalado aqui).

## Testado
Steam Deck, SteamOS 3.8, kernel `6.18.50-valve2-1-neptune-618`, adaptador `1111:1111` (Pandora 88M80) → `a69c:8d81` (AIC8800D80).
Wi-Fi 5 GHz (`wlan0`) associou e funcionou. Os avisos `aic_load_fw probe ... error -1` no dmesg são normais.
Se o adaptador ficar em `1111:1111`, desplugue e plugue de novo (a regra udev só vale para plugadas após a instalação).
