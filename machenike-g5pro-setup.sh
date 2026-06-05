#!/bin/bash
#
# Machenike G5 Pro - Script de Configuração para Linux
# Aplica a Solução 1 (Forçar modo XInput com USB Quirks + Udev + xpad)
# Testado em Zorin OS 18.1 (Ubuntu 24.04 Noble)
#
# Uso: chmod +x machenike-g5pro-setup.sh && sudo ./machenike-g5pro-setup.sh
#

set -e

echo "=============================================="
echo " Machenike G5 Pro - Configuração no Linux"
echo "=============================================="
echo ""

# --------------------------------------------------
# Passo 1: Criar regra Udev
# --------------------------------------------------
echo "[1/4] Criando regra udev..."

UDEV_FILE="/etc/udev/rules.d/98-joystick.rules"

cat > "$UDEV_FILE" << 'UDEVEOR'
# Machenike G5 Pro - Wired XInput mode (2345:e00b)
ACTION=="add", ATTRS{idVendor}=="2345", ATTRS{idProduct}=="e00b", RUN+="/sbin/modprobe xpad" RUN+="/bin/sh -c 'echo 2345 e00b > /sys/bus/usb/drivers/xpad/new_id'"

# Machenike G5 Pro - Wireless XInput mode (2345:e02f)
ACTION=="add", ATTRS{idVendor}=="2345", ATTRS{idProduct}=="e02f", RUN+="/sbin/modprobe xpad" RUN+="/bin/sh -c 'echo 2345 e02f > /sys/bus/usb/drivers/xpad/new_id'"
UDEVEOR

chmod 644 "$UDEV_FILE"
echo "  -> $UDEV_FILE criado"
echo ""

# --------------------------------------------------
# Passo 2: Aplicar USB Quirks em tempo real
# --------------------------------------------------
echo "[2/4] Aplicando USB quirks em tempo real..."

QUIRKS="2345:e00b:i,057e:2009:i,2345:e02f:i,2345:e02d:i"
echo -n "$QUIRKS" > /sys/module/usbcore/parameters/quirks
echo "  -> Quirks aplicados: $QUIRKS"
echo ""

# --------------------------------------------------
# Passo 3: Tornar quirks permanentes no GRUB
# --------------------------------------------------
echo "[3/4] Adicionando quirks ao GRUB (permanente)..."

GRUB_FILE="/etc/default/grub"
BACKUP_FILE="/etc/default/grub.bak.machenike.$(date +%Y%m%d%H%M%S)"

# Faz backup do grub original
cp "$GRUB_FILE" "$BACKUP_FILE"
echo "  -> Backup criado: $BACKUP_FILE"

# Verifica se os quirks já estão na linha
if grep -q "usbcore.quirks" "$GRUB_FILE"; then
    echo "  -> usbcore.quirks já existe no GRUB. Atualizando..."
    sed -i "s/GRUB_CMDLINE_LINUX_DEFAULT=\"\(.*\)usbcore\.quirks=[^\"]*\(.*\)\"/GRUB_CMDLINE_LINUX_DEFAULT=\"\1usbcore.quirks=$QUIRKS\2\"/" "$GRUB_FILE"
else
    echo "  -> Adicionando usbcore.quirks ao GRUB_CMDLINE_LINUX_DEFAULT..."
    sed -i "s/^GRUB_CMDLINE_LINUX_DEFAULT=\"\(.*\)\"/GRUB_CMDLINE_LINUX_DEFAULT=\"\1 usbcore.quirks=$QUIRKS\"/" "$GRUB_FILE"
fi

# Atualiza o GRUB
echo "  -> Atualizando configuração do GRUB..."
update-grub

echo ""

# --------------------------------------------------
# Passo 4: Carregar driver xpad (se não estiver carregado)
# --------------------------------------------------
echo "[4/4] Verificando driver xpad..."

if lsmod | grep -q "^xpad"; then
    echo "  -> Driver xpad já está carregado."
else
    echo "  -> Carregando driver xpad..."
    modprobe xpad
fi

echo ""
echo "=============================================="
echo " Configuração concluída!"
echo "=============================================="
echo ""
echo "PRÓXIMOS PASSOS:"
echo ""
echo "  1. REINICIE O SISTEMA (sudo reboot)"
echo "     para carregar os parâmetros GRUB com os quirks."
echo ""
echo "  2. Após o reboot, reconecte o dongle do controle"
echo "     ou conecte via USB."
echo ""
echo "  3. Verifique o modo com:"
echo "     lsusb | grep -i machenike"
echo "     (esperado: 2345:e02f para wireless, 2345:e00b para USB)"
echo ""
echo "  4. Abra a Steam e teste o botão HOME."
echo ""
echo "Para reverter: sudo cp $BACKUP_FILE /etc/default/grub && sudo update-grub"
echo ""
