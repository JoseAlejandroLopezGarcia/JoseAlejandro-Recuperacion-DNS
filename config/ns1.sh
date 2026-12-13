#!/usr/bin/env bash
# Provisión del servidor DNS primario (ns1)
set -xeu
export DEBIAN_FRONTEND=noninteractive

# 1. Instalar BIND9 y herramientas de prueba
apt-get update -y
apt-get install -y bind9 bind9utils bind9-doc dnsutils tcpdump

# 2. Copia de seguridad de los originales (-n no sobrescribe)
cp -n /etc/bind/named.conf.options /etc/bind/named.conf.options.backup
cp -n /etc/bind/named.conf.local /etc/bind/named.conf.local.backup

# 3. Copiar la configuración
cp -v /vagrant/files/named /etc/default/named
cp -v /vagrant/files/named.conf.options.ns1 /etc/bind/named.conf.options
cp -v /vagrant/files/named.conf.local.ns1 /etc/bind/named.conf.local
cp -v /vagrant/files/josealejandro.test.dns /var/lib/bind/
cp -v /vagrant/files/josealejandro.test.rev /var/lib/bind/

# 4. Comprobar la sintaxis (si algo falla, el script se para)
named-checkconf
named-checkzone josealejandro.test /var/lib/bind/josealejandro.test.dns
named-checkzone 57.168.192.in-addr.arpa /var/lib/bind/josealejandro.test.rev

# 5. Reiniciar y habilitar el servicio
systemctl restart named
systemctl enable named