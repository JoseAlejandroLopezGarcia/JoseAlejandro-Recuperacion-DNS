# Práctica: DNS con BIND (primario y secundario)
**Autor:** Jose Alejandro
## 1. Entorno
He usado Vagrant con `debian/bookworm64` y la red privada 192.168.57.0/24. La
zona es `josealejandro.test`.
| Máquina | IP | Función |
|---|---|---|
| ns1 | 192.168.57.10 | DNS primario |
| ns2 | 192.168.57.11 | DNS secundario |
| cliente | 192.168.57.20 | Pruebas |
En el `Vagrantfile` cada máquina tiene su nombre, su IP privada y su script
de la carpeta `config/`. Se crean en orden: ns1, ns2 y cliente, porque ns2
necesita a ns1 para copiar las zonas.
```ruby
config.vm.define "ns1" do |ns1|
ns1.vm.hostname = "ns1"
ns1.vm.network "private_network", ip: "192.168.57.10"
ns1.vm.provision "shell", path: "config/ns1.sh"
end
```
Para desplegarlo todo:
```bash
vagrant up
```
![Máquinas en marcha](01-status.png)
## 2. Instalación
En los dos servidores se instala BIND9 desde los repositorios oficiales
(`config/ns1.sh` y `config/ns2.sh`):
```bash
apt-get update -y
apt-get install -y bind9 bind9utils bind9-doc dnsutils
```
En ns1 se instala además `tcpdump`, para ver el reenvío.
Los scripts hacen lo mismo en cada servidor: instalan, guardan una copia
`.backup` de los ficheros originales, copian la configuración desde `files/`,
comprueban la sintaxis y reinician el servicio:
```bash
named-checkconf
systemctl restart named
systemctl enable named
```
En ns1 también se comprueban las dos zonas con `named-checkzone`.
## 3. Configuración
### 3.1. Solo IPv4 (/etc/default/named)
```bash
OPTIONS="-u bind -4"
```
### 3.2. Opciones generales (/etc/bind/named.conf.options)
```text
acl confiables {
127.0.0.1;
192.168.57.0/24;
};
options {
directory "/var/cache/bind";
forwarders { 1.1.1.1; };
forward only;
allow-transfer { none; };
listen-on port 53 { 127.0.0.1; 192.168.57.10; };
recursion yes;
allow-recursion { confiables; };
dnssec-validation yes;
};
```
- `acl confiables`: los equipos que pueden usar el servidor para preguntar
por otros dominios.
- `forwarders` y `forward only`: esas consultas se envían siempre a 1.1.1.1.
- `recursion yes`: permite resolverlas y guardar la respuesta en caché.
- `allow-transfer { none; }`: por defecto nadie puede copiar una zona.
- `listen-on`: IP en las que escucha. En ns2 es la única línea que cambia
(192.168.57.11).
### 3.3. Zonas en ns1 (/etc/bind/named.conf.local)
```text
zone "josealejandro.test" {
type master;
file "/var/lib/bind/josealejandro.test.dns";
allow-transfer { 192.168.57.11; };
notify yes;
};
zone "57.168.192.in-addr.arpa" {
    type master;
file "/var/lib/bind/josealejandro.test.rev";
allow-transfer { 192.168.57.11; };
notify yes;
};
```
ns1 es `master`: tiene los ficheros originales. `allow-transfer` deja copiar
las zonas solo a ns2 y `notify` le avisa cuando cambian.
### 3.4. Zonas en ns2 (/etc/bind/named.conf.local)
```text
zone "josealejandro.test" {
type slave;
masters { 192.168.57.10; };
file "/var/lib/bind/josealejandro.test.dns";
};
zone "57.168.192.in-addr.arpa" {
type slave;
masters { 192.168.57.10; };
file "/var/lib/bind/josealejandro.test.rev";
};
```
ns2 es `slave`: no escribo sus ficheros de zona, los descarga de ns1.
### 3.5. Zona directa (/var/lib/bind/josealejandro.test.dns)
```text
$TTL 86400
@ IN SOA ns1.josealejandro.test. admin.josealejandro.test. (
2026121301 ; Serial
3600 ; Refresh
1800 ; Retry
604800 ; Expire
86400 ) ; Negative Cache TTL
@ IN NS ns1.josealejandro.test.
@ IN NS ns2.josealejandro.test.
@ IN MX 10 mail.josealejandro.test.
ns1.josealejandro.test. IN A 192.168.57.10
ns2.josealejandro.test. IN A 192.168.57.11
server1.josealejandro.test. IN A 192.168.57.100
server2.josealejandro.test. IN A 192.168.57.101
mail.josealejandro.test. IN A 192.168.57.102
www.josealejandro.test. IN CNAME server1.josealejandro.test.
```
- `SOA`: datos de la zona. ns2 compara el `Serial` para saber si tiene que
volver a copiarla.
- `NS`: los servidores DNS de la zona.
- `MX`: el servidor de correo, con prioridad 10.
- `A`: la IP de cada nombre.
- `CNAME`: `www` es un alias de `server1`.
### 3.6. Zona inversa (/var/lib/bind/josealejandro.test.rev)
Tiene el mismo `SOA` y los mismos `NS`, y un `PTR` por cada IP:
```text
10 IN PTR ns1.josealejandro.test.
11 IN PTR ns2.josealejandro.test.
100 IN PTR server1.josealejandro.test.
101 IN PTR server2.josealejandro.test.
102 IN PTR mail.josealejandro.test.
## 4. Pruebas de la zona directa e inversa
En el cliente, el script `test.sh` consulta todos los registros en ns1 y ns2:
```bash
bash /vagrant/test.sh
```
![Registros en ns1](02-registros-ns1.png)
![Registros en ns2](03-registros-ns2.png)
También con nslookup:
```bash
nslookup www.josealejandro.test
nslookup 192.168.57.102
```
![nslookup](04-nslookup.png)
## 5. Reenvío
En ns1 dejo `tcpdump` escuchando:
```bash
sudo tcpdump -n -i any port 53 and host 1.1.1.1
```
En el cliente pregunto por un dominio externo:
```bash
dig @192.168.57.10 www.debian.org
```
En la captura se ve que ns1 envía la consulta a 1.1.1.1.
![Reenvío](05-reenvio.png)
## 6. Caché
En el cliente hago dos veces la misma consulta. La segunda tarda menos porque
la respuesta ya está guardada:
```bash
dig @192.168.57.10 www.wikipedia.org
dig @192.168.57.10 www.wikipedia.org
```
![Consultas repetidas](06-cache-dig.png)
En ns1 vuelco la caché a un fichero y busco la respuesta:
```bash
sudo rndc dumpdb -cache
sudo grep -i wikipedia /var/cache/bind/named_dump.db
```
![Volcado de la caché](07-cache-volcado.png)
## 7. Transferencia de zona
### 7.1. Registros del sistema
En ns2 fuerzo una transferencia y miro el log:
```bash
sudo rndc retransfer josealejandro.test
sudo journalctl -u named --no-pager | grep -i transfer
ls -l /var/lib/bind/
```
![Log de ns2](08-log-ns2.png)
En ns1:
```bash
sudo journalctl -u named --no-pager | grep -i axfr
```
![Log de ns1](09-log-ns1.png)
### 7.2. AXFR desde el secundario
En ns2:
```bash
dig @192.168.57.10 josealejandro.test AXFR
dig @192.168.57.10 57.168.192.in-addr.arpa AXFR
```
![AXFR desde ns2](10-axfr-ns2.png)
### 7.3. AXFR desde otro equipo
Los mismos comandos desde el cliente fallan, porque su IP no está permitida:
![AXFR desde el cliente](11-axfr-cliente.png)
En ns1 queda registrado como denegado:
```bash
sudo journalctl -u named --no-pager | grep -i denied
```
![Petición denegada](12-denegado-log.png)