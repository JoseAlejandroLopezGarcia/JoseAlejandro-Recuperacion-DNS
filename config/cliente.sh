#!/usr/bin/env bash
# Provisión del cliente de pruebas
set -xeu
export DEBIAN_FRONTEND=noninteractive

# 1. Instalar dig y nslookup
apt-get update -y
apt-get install -y dnsutils

# 2. Usar nuestros servidores DNS
rm -f /etc/resolv.conf
cat <<EOF > /etc/resolv.conf
# DNS de la práctica: primario y secundario
nameserver 192.168.57.10
nameserver 192.168.57.11
search josealejandro.test
EOF

# 3. Ejecutar las pruebas
bash /vagrant/test.sh