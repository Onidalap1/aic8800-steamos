#!/usr/bin/env bash
# Instala o driver Linux do AIC8800D80 (Wi-Fi 6 USB) no SteamOS / Steam Deck.
# Baseado em https://github.com/shenmintao/aic8800d80 (GPL-2.0). NÃO testado em hardware real.
# Uso:  sudo ./install-steamos.sh [main|legacy-mcu1]
set -euo pipefail
BRANCH="${1:-main}"
[ "$(id -u)" = 0 ] || { echo "Rode com sudo"; exit 1; }

WORK=/home/deck/aic8800d80-src
echo "==> Desbloqueando sistema de arquivos (somente leitura)"
steamos-readonly disable
trap 'steamos-readonly enable || true' EXIT

echo "==> Inicializando chaves do pacman"
pacman-key --init
pacman-key --populate archlinux
pacman-key --populate holo || true

echo "==> Instalando dependências"
KVER=$(uname -r)
# Pacote do kernel em uso (ex.: linux-neptune-618) -> headers com o MESMO nome + versão
KPKG=$(pacman -Qqo "/usr/lib/modules/$KVER/vmlinuz" 2>/dev/null || true)
if [ -n "$KPKG" ]; then HDR="${KPKG}-headers"
else HDR="linux-neptune-$(echo "$KVER" | sed -n -E 's/.*neptune-([0-9]+).*/\1/p')-headers"; fi
echo "    kernel: $KVER  ->  headers: $HDR"
pacman -Sy --needed --noconfirm base-devel dkms git usbutils iw usb_modeswitch "$HDR"
test -r "/usr/lib/modules/$KVER/build/Makefile" || {
  echo "Headers não batem com o kernel em uso ($KVER). Instale o pacote linux-neptune*-headers correto e rode de novo."; exit 1; }

echo "==> Baixando driver (branch: $BRANCH)"
rm -rf "$WORK"
git clone --depth 1 -b "$BRANCH" https://github.com/shenmintao/aic8800d80 "$WORK"
cd "$WORK"
chmod +x install.sh
./install.sh

echo
echo "Pronto. Reinicie e confira:  lsusb | grep -i -E '368b|a69c|2604|2357';  dmesg | grep -i aic;  iw dev"
echo "Se o log mostrar chip_mcu_id=1, rode:  sudo $0 legacy-mcu1"
echo "AVISO: atualizações do SteamOS apagam o driver; rode este script de novo após atualizar."
