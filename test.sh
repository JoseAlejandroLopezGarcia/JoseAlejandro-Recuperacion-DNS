#!/usr/bin/env bash
# Pruebas de todos los registros en ns1 y ns2
DOMINIO="josealejandro.test"

for SERVIDOR in 192.168.57.10 192.168.57.11; do
  echo "========== Servidor $SERVIDOR =========="

  echo "--- Registros A ---"
  for NOMBRE in ns1 ns2 server1 server2 mail; do
    echo "$NOMBRE.$DOMINIO -> $(dig @$SERVIDOR $NOMBRE.$DOMINIO A +short)"
  done

  echo "--- CNAME de www ---"
  dig @$SERVIDOR www.$DOMINIO CNAME +short

  echo "--- MX ---"
  dig @$SERVIDOR $DOMINIO MX +short

  echo "--- NS ---"
  dig @$SERVIDOR $DOMINIO NS +short

  echo "--- SOA ---"
  dig @$SERVIDOR $DOMINIO SOA +short

  echo "--- Zona inversa (PTR) ---"
  for NUM in 10 11 100 101 102; do
    echo "192.168.57.$NUM -> $(dig @$SERVIDOR -x 192.168.57.$NUM +short)"
  done

  echo "--- Reenvío (dominio externo) ---"
  dig @$SERVIDOR www.google.es +short
done