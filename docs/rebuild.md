# Rebuild steps

1. Create four Ubuntu Server 24.04 VMs: 4 vCPUs, 6 GB RAM, 40 GB disk, first network card on NAT, second on host-only.
   Extend the root volume to the full disk.
2. Give each node its own hostname, machine-id and static IP (`config/netplan-example.yaml`).
   Put all four names in `/etc/hosts` and allow passwordless SSH and sudo from ctl1 to all four nodes, including ctl1 itself.
3. On ctl1, install kolla-ansible:

   ```bash
   sudo apt update && sudo apt install -y git python3-venv python3-dev libffi-dev gcc libssl-dev libdbus-glib-1-dev
   git clone https://github.com/Abdirhman0/openstack-high-availability && cd openstack-high-availability
   python3 -m venv ~/kolla-venv && source ~/kolla-venv/bin/activate
   pip install 'ansible>=12,<13' git+https://opendev.org/openstack/kolla-ansible@stable/2026.1
   sudo mkdir -p /etc/kolla && sudo chown $USER /etc/kolla
   cp ~/kolla-venv/share/kolla-ansible/etc_examples/kolla/* /etc/kolla/
   cp ~/kolla-venv/share/kolla-ansible/ansible/inventory/multinode ~/multinode
   kolla-ansible install-deps
   kolla-genpwd
   ```

4. Edit `~/multinode` with `config/multinode-groups.ini` and append `config/globals.yml` to `/etc/kolla/globals.yml`.
5. Deploy. In our lab the image download and the deploy took about 20 minutes each.

   ```bash
   kolla-ansible bootstrap-servers -i ~/multinode
   kolla-ansible prechecks -i ~/multinode --use-test-images
   kolla-ansible pull -i ~/multinode
   kolla-ansible deploy -i ~/multinode
   kolla-ansible post-deploy -i ~/multinode
   ```

6. Install the client in its own environment and copy the scripts to the home folder:

   ```bash
   python3 -m venv ~/os-venv && ~/os-venv/bin/pip install python-openstackclient
   cp scripts/*.sh ~/ && chmod +x ~/*.sh
   ~/full-test.sh
   ```

7. Connect the instance to the outside through an HA router. `192.168.174.0/24` is our host-only network, so use your own.

   ```bash
   source /etc/kolla/admin-openrc.sh; O=~/os-venv/bin/openstack
   $O network create ext-net --external --provider-network-type flat --provider-physical-network physnet1
   $O subnet create ext-subnet --network ext-net --subnet-range 192.168.174.0/24 --gateway 192.168.174.1 \
     --no-dhcp --allocation-pool start=192.168.174.50,end=192.168.174.99
   $O router create demo-router --ha
   $O router set demo-router --external-gateway ext-net
   $O router add subnet demo-router demo-subnet
   FIP=$($O floating ip create ext-net -f value -c floating_ip_address)
   $O server add floating ip demo-vm $FIP; echo $FIP
   ```

8. Ping that address from the laptop and run `~/failover-test.sh`. It powers off a controller.
   The script stops if the VIP is on ctl1. In that case run `sudo docker restart keepalived` on ctl1 and check `~/health.sh`
   again. To repeat our ping result, the active router must be on the same controller as the VIP. Check it with
   `$O network agent list --router demo-router --long`. Switch that VM on again
   in VMware afterwards, and wait for `~/health.sh` to show full numbers before the next run.

If all three controllers were shut down together, the database does not start by itself. Run
`kolla-ansible mariadb-recovery -i ~/multinode` from ctl1.
