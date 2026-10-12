# -*- mode: ruby -*-
# vi: set ft=ruby :
#
# Laboratorio LFCS: dos nodos, uno de cada familia, porque el examen es
# independiente de la distribución. Las boxes se pueden cambiar por variable
# de entorno (por ejemplo, para usar boxes con soporte libvirt):
#
#   LFCS_UBUNTU_BOX=... LFCS_ALMA_BOX=... vagrant up

NODES = {
  "ubuntu" => { box: ENV.fetch("LFCS_UBUNTU_BOX", "bento/ubuntu-24.04"), ip: "192.168.56.11" },
  "alma"   => { box: ENV.fetch("LFCS_ALMA_BOX",   "bento/almalinux-9"),  ip: "192.168.56.12" },
}

Vagrant.configure("2") do |config|
  # rsync funciona igual con VirtualBox y libvirt. Los cambios del host se
  # sincronizan con `vagrant rsync` (scripts/lab lo hace antes de cada escenario).
  config.vm.synced_folder ".", "/vagrant", type: "rsync",
    rsync__exclude: [".git/", ".vagrant/"]

  NODES.each do |name, spec|
    config.vm.define name, primary: name == "ubuntu" do |node|
      node.vm.box      = spec[:box]
      node.vm.hostname = name
      node.vm.network "private_network", ip: spec[:ip]

      node.vm.provider "virtualbox" do |vb|
        vb.name   = "lfcs-#{name}"
        vb.memory = 1024
        vb.cpus   = 1
      end

      node.vm.provider "libvirt" do |lv|
        lv.memory = 1024
        lv.cpus   = 1
      end

      node.vm.provision "shell", path: "provision/base.sh"
    end
  end
end
