#!/usr/bin/env bash
# Provisión del servidor DNS secundario (ns2)
set -xeu
export DEBIAN_FRONTEND=noninteractive

# 1. Instalar BIND9 y herramientas de prueba
apt-get update -y
apt-get install -y bind9 bind9utils bind9-doc dnsutils

# 2. Copia de seguridad de los originales
cp -n /etc/bind/named.conf.options /etc/bind/named.conf.options.backup
cp -n /etc/bind/named.conf.local /etc/bind/named.conf.local.backup

# 3. Copiar la configuración (las zonas NO: llegan por transferencia)
cp -v /vagrant/files/named /etc/default/named
cp -v /vagrant/files/named.conf.options.ns2 /etc/bind/named.conf.options
cp -v /vagrant/files/named.conf.local.ns2 /etc/bind/named.conf.local

# 4. Comprobar la sintaxis
named-checkconf

# 5. Reiniciar y habilitar el servicio
systemctl restart named
systemctl enable named