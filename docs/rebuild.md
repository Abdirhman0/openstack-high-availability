# Rebuild steps

1. Create four Ubuntu Server 24.04 VMs: 4 vCPUs, 6 GB RAM, 40 GB disk, first network card on NAT, second on host-only.
   Extend the root volume to the full disk.
2. Give each node its own hostname, machine-id and static IP (`config/netplan-example.yaml`).
   Put all four names in `/etc/hosts` and allow passwordless SSH and sudo from ctl1.
3. On ctl1, install kolla-ansible:

   ```bash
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

If all three controllers were shut down together, the database does not start by itself. Run
`kolla-ansible mariadb-recovery -i ~/multinode` from ctl1.
