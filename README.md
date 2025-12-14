# MariaDB Galera Cluster - Infrastructure as Code

This project provides Infrastructure as Code (IaC) for deploying a 5-node MariaDB Galera Cluster on ParsPack cloud using Terraform and Ansible.

## Architecture

```
┌───────────────────────────────────────────────────────────────────────────────────┐
│                                  ParsPack Cloud                                   │
│                                                                                   │
│  ┌───────────┐  ┌───────────┐  ┌───────────┐  ┌───────────┐  ┌───────────┐        │
│  │ mariadb-1 │  │ mariadb-2 │  │ mariadb-3 │  │ mariadb-4 │  │ mariadb-5 │        │
│  │ (Debian12)│  │ (Debian12)│  │ (Debian12)│  │ (Debian12)│  │ (Debian12)│        │
│  │ Public IP │  │ Public IP │  │ Public IP │  │ Public IP │  │ Public IP │        │
│  │           │  │           │  │           │  │           │  │           │        │
│  │  MariaDB  │◄─┤  MariaDB  │◄─┤  MariaDB  │◄─┤  MariaDB  │◄─┤  MariaDB  │        │
│  │  Galera   │──►  Galera   │──►  Galera   │──►  Galera   │──►  Galera   │        │
│  │           │  │           │  │           │  │           │  │           │        │
│  └───────────┘  └───────────┘  └───────────┘  └───────────┘  └───────────┘        │
│                                                                                   │
│                    Synchronous Replication (Galera Cluster)                       │
└───────────────────────────────────────────────────────────────────────────────────┘
```

**Features:**
- 5-node Galera cluster with synchronous replication
- Automatic failover and recovery
- No single point of failure
- Simple architecture without arbitrators or load balancers
- Each VM has a public IP address provided by ParsPack

## Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.0
- [Ansible](https://docs.ansible.com/ansible/latest/installation_guide/intro_installation.html) >= 2.9
- ParsPack (Abrha) account with API credentials
- SSH key pair for VM authentication

## Project Structure

```
.
├── Terraform/
│   ├── provider.tf              # Provider configuration
│   ├── main.tf                  # Main resources (VPC, VMs, SSH keys)
│   ├── variables.tf             # Variable definitions
│   ├── outputs.tf               # Output definitions
│   └── terraform.tfvars.example # Example configuration
│
├── Ansible/
│   ├── ansible.cfg              # Ansible configuration
│   ├── host.ini                 # Inventory file
│   ├── passwords.yml.example    # Password template (copy to passwords.yml)
│   ├── install_mariadb-cluster.yaml  # Main playbook
│   └── roles/
│       ├── common/              # Server initialization role
│       │   └── tasks/
│       │       └── main.yml
│       └── setup_mariadb_galera/ # MariaDB Galera role
│           ├── defaults/
│           │   └── main.yml
│           ├── handlers/
│           │   └── main.yml
│           ├── tasks/
│           │   ├── main.yml
│           │   ├── install.yml
│           │   ├── configure.yml
│           │   └── bootstrap.yml
│           └── templates/
│               └── 60-galera.cnf.j2
│
└── README.md
```

## Quick Start

### Step 1: Provision Infrastructure with Terraform

```bash
cd Terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your values, then run:

```bash
terraform init
terraform plan
terraform apply
```

### Step 2: Update Ansible Inventory

After Terraform creates the VMs, get the public IP addresses:

```bash
terraform output vm_ips
```

Update `Ansible/host.ini` with the actual public IPs:

```ini
[mariadb_cluster]
mariadb-1 ansible_host=185.x.x.1 node_address=185.x.x.1
mariadb-2 ansible_host=185.x.x.2 node_address=185.x.x.2
mariadb-3 ansible_host=185.x.x.3 node_address=185.x.x.3
mariadb-4 ansible_host=185.x.x.4 node_address=185.x.x.4
mariadb-5 ansible_host=185.x.x.5 node_address=185.x.x.5

[mariadb_cluster:vars]
ansible_user=root
ansible_python_interpreter=/usr/bin/python3
```

**Note:** ParsPack provides a public IP address for each VM. Use the same public IP for both `ansible_host` and `node_address`.

### Step 3: Configure Passwords

Create the password file from the template:

```bash
cd Ansible
cp passwords.yml.example passwords.yml
```

Edit `passwords.yml` with your secure passwords:

```yaml
mariadb_root_password: "YourSecureRootPassword123!"
mariadb_admin_password: "YourSecureAdminPassword123!"
```

**Security Note:** The `passwords.yml` file is excluded from version control via `.gitignore`. Never commit this file to your repository.

### Step 4: Deploy MariaDB Cluster with Ansible

```bash
cd Ansible
ansible-playbook install_mariadb-cluster.yaml
```

Optional: Set SSH public key for server initialization:

```bash
export SSH_PUBLIC_KEY="ssh-rsa AAAAB3... your-email@example.com"
ansible-playbook install_mariadb-cluster.yaml
```

## Configuration

### Terraform Variables

| Variable         | Description      | Default                    |
|------------------|------------------|----------------------------|
| `abrha_api_key`  | ParsPack API key | -                          |
| `ssh_public_key` | SSH public key   | -                          |
| `region`         | ParsPack region  | `tehran3`                  |
| `vm_count`       | Number of VMs    | `5`                        |
| `vm_size`        | VM size          | `irVPS2`                   |
| `image_slug`     | OS image         | `debian12-cloudinit-qcow2` |

### Ansible Variables

Passwords are configured in `passwords.yml`:

| Variable                 | Description           |
|--------------------------|-----------------------|
| `mariadb_root_password`  | MariaDB root password |
| `mariadb_admin_password` | Admin user password   |

Other variables can be modified in `install_mariadb-cluster.yaml`:

| Variable               | Description         | Default          |
|------------------------|---------------------|------------------|
| `mariadb_cluster_name` | Galera cluster name | `galera_cluster` |
| `mariadb_admin_user`   | Admin username      | `admin`          |

## Verification

### Check Cluster Status

On any node:

```bash
mariadb -e "SHOW STATUS LIKE 'wsrep_%';"
```

Key values to verify:
- `wsrep_cluster_size`: Should be `5`
- `wsrep_cluster_status`: Should be `Primary`
- `wsrep_local_state_comment`: Should be `Synced`
- `wsrep_ready`: Should be `ON`
- `wsrep_connected`: Should be `ON`

### Connect with Admin User

```bash
mariadb -u admin -p -h PUBLIC_IP_OF_ANY_NODE
```

## Recovery Procedures

### Single Node Failure

The node will automatically rejoin the cluster when it comes back online.

### Full Cluster Shutdown

1. Find the most up-to-date node by checking on each node:

```bash
cat /var/lib/mysql/grastate.dat
```

2. Bootstrap from the node with highest `seqno`:

```bash
galera_new_cluster
```

3. Start MariaDB on other nodes:

```bash
systemctl start mariadb
```

## Cleanup

```bash
cd Terraform
terraform destroy
```

## Security Notes

1. **Change default passwords** in `passwords.yml` before deployment
2. **Never commit `terraform.tfvars`** with real credentials
3. **Never commit `passwords.yml`** to version control
4. **Restrict network access** using firewall rules
5. Consider enabling **SSL/TLS** for replication traffic in production

## Acknowledgments

Special thanks to Mahdi Bahrami, Alireza Pourabedin, and ParsPack for their support and for providing a free test environment on their cloud platform.

## License

MIT
