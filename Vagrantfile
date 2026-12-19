# -*- mode: ruby -*-
# vi: set ft=ruby :
#
# Laboratorio LFCS: tres nodos.
#
#   ubuntu  192.168.56.11  nodo de práctica, familia Debian (primario)
#   alma    192.168.56.12  nodo de práctica, familia Red Hat (SELinux)
#   server  192.168.56.10  servicios de apoyo: NFS, NTP, LDAP, backends HTTP
#
# Los nodos de práctica tienen además:
#   - 3 discos vacíos de 2 GB (vdb, vdc, vdd) para LVM, swap y filesystems
#   - 2 placas de red sin configurar en la red 192.168.57.0/24, para bonding y bridges
#   - virtualización anidada, para practicar libvirt dentro del nodo
#
# La box se elige según el proveedor (libvirt o VirtualBox) y se puede pisar por variable:
#
#   LFCS_UBUNTU_BOX=... LFCS_ALMA_BOX=... vagrant up

BOXES = {
  ubuntu: { "libvirt" => "cloud-image/ubuntu-24.04", "virtualbox" => "bento/ubuntu-24.04" },
  alma:   { "libvirt" => "almalinux/9",              "virtualbox" => "bento/almalinux-9" },
}

NODES = {
  "server" => { family: :ubuntu, ip: "192.168.56.10", memory: 1024, cpus: 1, practice: false },
  "ubuntu" => { family: :ubuntu, ip: "192.168.56.11", memory: 2048, cpus: 2, practice: true, aux: 21 },
  "alma"   => { family: :alma,   ip: "192.168.56.12", memory: 2048, cpus: 2, practice: true, aux: 31 },
}

EXTRA_DISKS = %w[vdb vdc vdd]
DISK_SIZE   = 2 # GB

def box_for(family, provider)
  ENV.fetch("LFCS_#{family.upcase}_BOX", BOXES[family][provider])
end

Vagrant.configure("2") do |config|
  # rsync funciona igual con VirtualBox y libvirt. Los cambios del host se
  # sincronizan con `vagrant rsync` (scripts/lab lo hace antes de cada escenario).
  config.vm.synced_folder ".", "/vagrant", type: "rsync",
    rsync__exclude: [".git/", ".vagrant/"]

  NODES.each do |name, spec|
    config.vm.define name, primary: name == "ubuntu", autostart: true do |node|
      node.vm.hostname = "#{name}.lab.local"
      node.vm.network "private_network", ip: spec[:ip]

      if spec[:practice]
        # Dos placas para bonding/bridge. La IP solo define la red del lado del host:
        # el nodo no las configura (auto_config: false).
        2.times do |i|
          node.vm.network "private_network",
            ip: "192.168.57.#{spec[:aux] + i}", auto_config: false,
            libvirt__network_name: "lfcs-aux", libvirt__dhcp_enabled: false,
            libvirt__forward_mode: "none", virtualbox__intnet: "lfcs-aux"
        end
      end

      node.vm.provider "libvirt" do |lv, override|
        override.vm.box = box_for(spec[:family], "libvirt")
        lv.memory = spec[:memory]
        lv.cpus   = spec[:cpus]
        if spec[:practice]
          lv.nested   = true
          lv.cpu_mode = "host-passthrough"
          EXTRA_DISKS.each { |d| lv.storage :file, size: "#{DISK_SIZE}G", device: d, type: "qcow2" }
        end
      end

      node.vm.provider "virtualbox" do |vb, override|
        override.vm.box = box_for(spec[:family], "virtualbox")
        vb.name   = "lfcs-#{name}"
        vb.memory = spec[:memory]
        vb.cpus   = spec[:cpus]
        if spec[:practice]
          vb.customize ["modifyvm", :id, "--nested-hw-virt", "on"]
          # Los discos extra en VirtualBox necesitan VAGRANT_EXPERIMENTAL=disks.
          if ENV.fetch("VAGRANT_EXPERIMENTAL", "").include?("disks")
            EXTRA_DISKS.each { |d| override.vm.disk :disk, name: d, size: "#{DISK_SIZE}GB" }
          end
        end
      end

      node.vm.provision "base", type: "shell", path: "provision/base.sh"
      node.vm.provision "server", type: "shell", path: "provision/server.sh" if name == "server"
    end
  end
end
