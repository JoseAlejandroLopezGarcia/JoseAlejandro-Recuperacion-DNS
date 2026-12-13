# -*- mode: ruby -*-
# vi: set ft=ruby :

Vagrant.configure("2") do |config|
  # Misma imagen de Debian para todas las maquinas
  config.vm.box = "debian/bookworm64"

  # Servidor DNS primario
  config.vm.define "ns1" do |ns1|
    ns1.vm.hostname = "ns1"
    ns1.vm.network "private_network", ip: "192.168.57.10"
    ns1.vm.provision "shell", path: "config/ns1.sh"
  end
    # Servidor DNS secundario
  config.vm.define "ns2" do |ns2|
    ns2.vm.hostname = "ns2"
    ns2.vm.network "private_network", ip: "192.168.57.11"
    ns2.vm.provision "shell", path: "config/ns2.sh"
  end
    # Cliente para las pruebas
  config.vm.define "cliente" do |cliente|
    cliente.vm.hostname = "cliente"
    cliente.vm.network "private_network", ip: "192.168.57.20"
    cliente.vm.provision "shell", path: "config/cliente.sh"
  end
end 