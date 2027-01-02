#!/bin/bash
# Instala el cerebro de Jadetron en un servidor Linux con systemd. Se puede repetir.
# Uso: sudo ./instala.sh USUARIO      (el usuario normal que ya tiene Claude Code instalado y con sesión iniciada)
set -e
U=$1; [ "$(id -u)" = 0 ] || { echo 'Córrelo con sudo'; exit 1; }
[ -n "$U" ] && id "$U" >/dev/null 2>&1 || { echo 'Uso: sudo ./instala.sh USUARIO'; exit 1; }
[ "$U" != root ] || { echo 'Usa un usuario normal: lo que le pidas por voz corre con sus permisos'; exit 1; }
H=$(getent passwd "$U" | cut -d: -f6)
for x in socat python3; do command -v $x >/dev/null || { echo "falta $x"; exit 1; }; done
C=$(su - "$U" -c 'command -v claude') || { echo "falta Claude Code para $U"; exit 1; }
# usuario de entrada: solo puede abrir el puente, nada más
id jadetron >/dev/null 2>&1 || useradd --system --create-home --home-dir /var/lib/jadetron --shell /bin/sh jadetron
install -d -m 700 -o jadetron -g jadetron /var/lib/jadetron/.ssh
A=/var/lib/jadetron/.ssh/authorized_keys; [ -f $A ] || install -m 600 -o jadetron -g jadetron /dev/null $A
usermod -aG jadetron "$U"
D=$(cd "$(dirname "$0")" && pwd); install -d /opt/jadetron; install -m 755 "$D/cerebro.py" /opt/jadetron/; install -m 755 "$D/jadetron" /usr/local/bin/jadetron
cat > /etc/systemd/system/jadetron-cerebro.service <<F
[Unit]
Description=Cerebro de Jadetron (Claude residente para la app del celular)
After=network-online.target
Wants=network-online.target
StartLimitIntervalSec=0
[Service]
User=$U
SupplementaryGroups=jadetron
Environment=HOME=$H PATH=$(dirname "$C"):/usr/local/bin:/usr/bin:/bin
ExecStart=/usr/bin/python3 /opt/jadetron/cerebro.py
StateDirectory=jadetron-cerebro
StateDirectoryMode=0700
RuntimeDirectory=jadetron
RuntimeDirectoryMode=0755
Restart=always
RestartSec=3
MemoryMax=4G
[Install]
WantedBy=multi-user.target
F
systemctl daemon-reload; systemctl enable -q jadetron-cerebro; systemctl restart jadetron-cerebro; sleep 2; systemctl is-active jadetron-cerebro
echo; echo 'Llave pública de este servidor (tercer renglón de assets/servidor.txt):'; cut -d' ' -f1,2 /etc/ssh/ssh_host_ecdsa_key.pub
echo; echo "Falta autorizar tu celular: agrega su llave a $A en un renglón:"
echo 'restrict,command="/usr/bin/socat - UNIX-CONNECT:/run/jadetron/puente.sock" ecdsa-sha2-nistp256 LLAVE_DEL_CELULAR'
