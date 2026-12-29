# Terraform Provisioner Lab

A hands-on Terraform project exploring infrastructure provisioning and remote configuration using Floci, Docker, Amazon Linux 2023, SSH and Nginx.

## Project overview

This project was designed to understand Terraform provisioners, especially how Terraform can connect to a remote machine, transfer configuration files and execute commands.

Instead of creating a real AWS EC2 instance, the project uses Floci to simulate AWS infrastructure locally.

The simulated EC2 instance is represented by a Docker container running Amazon Linux 2023.

## Architecture

```text
Windows 11 Host
    |
    v
QEMU Virtual Machine
    |
    v
Alpine Linux
    |
    +---- Terraform
    |       |
    |       +---- AWS Provider
    |               |
    |               v
    |             Floci
    |          localhost:4566
    |               |
    |               v
    |        Simulated EC2 instance
    |        Amazon Linux 2023
    |        (Docker container)
    |               |
    |               ^
    |               |
    |          SSH port 2200
    |               |
    +---------------+
                    |
             Terraform connection
                    |
             +------+------+
             |             |
         remote-exec      file
             |             |
       Install Nginx   Transfer nginx.conf
             |             |
             +------+------+
                    |
              remote-exec
                    |
             Test and start
                 Nginx
                    |
                    v
              HTTP port 80
                    |
                    v
             HTTP 200 response
```

## Technologies

- Terraform
- AWS Provider (`hashicorp/aws`)
- Floci 2.6.0
- Docker Engine
- Amazon Linux 2023
- OpenSSH
- Nginx
- Alpine Linux
- QEMU

## Project structure

```text
terraform-provisioner-lab/
├── main.tf
├── nginx.conf
├── .terraform.lock.hcl
├── .gitignore
├── floci-ec2-key       # Private key; never commit
├── floci-ec2-key.pub   # Public key
└── terraform.tfstate   # Generated state; never commit
```

The Terraform configuration references the SSH keys locally. The private key must be generated separately and kept outside version control.

## Architecture and implementation

### 1. AWS provider configuration

Terraform uses the HashiCorp AWS provider, configured to communicate with Floci:

`http://localhost:4566`

The provider uses local test credentials because the project does not connect to real AWS.

### 2. SSH key pair

The `aws_key_pair.lab` resource registers the public key with Floci.

The private key is used by Terraform's SSH connection block.

### 3. Simulated EC2 instance

The `aws_instance.web` resource creates an instance using:

- AMI: `ami-amazonlinux2023`
- Instance type: `t2.micro`
- Region: `us-east-1`

Floci represents this simulated instance using a Docker container.

This is a local simulation, not a real EC2 deployment.

### 4. Terraform data resource

The `terraform_data.configure_web` resource separates the configuration tasks from the EC2 resource.

It uses `triggers_replace` to detect changes to:

- The EC2 instance ID
- The SHA256 hash of `nginx.conf`

This means a configuration change can trigger the configuration resource to be replaced without automatically replacing the EC2 instance.

### 5. SSH connection

Terraform connects to the simulated instance through:

- Host: `127.0.0.1`
- Port: `2200`
- User: `root`
- Authentication: SSH private key

The connection demonstrates how Terraform communicates with a remote Linux machine.

### 6. Remote-exec provisioner

The first `remote-exec` block installs Nginx and creates the configuration directory.

```bash
dnf install -y nginx
mkdir -p /etc/nginx/conf.d
```

### 7. File provisioner

The `file` provisioner transfers the local Nginx configuration to:

`/etc/nginx/conf.d/default.conf`

This demonstrates how Terraform can transfer local files to a remote machine.

### 8. Second remote-exec provisioner

The final `remote-exec` block:

- Tests the Nginx configuration.
- Checks whether Nginx is already running.
- Reloads it when appropriate.
- Starts it when no valid process is running.

This makes the configuration process more resilient to repeated executions.

## Nginx configuration

The custom configuration uses:

- HTTP port 80
- Server name `terraform-managed.local`
- Plain-text response

The expected response is:

```text
Updated through Terraform!
```

## Verification

The final test was performed inside the simulated EC2 container:

```bash
docker exec <ec2-container-name> curl -i http://localhost
```

Expected result:

```text
HTTP/1.1 200 OK
Server: nginx/1.30.8

Updated through Terraform!
```

The project successfully delivered the configuration, tested Nginx and verified the HTTP response.

## Troubleshooting lessons

This project involved substantial Linux troubleshooting.

The SSH connection initially failed with:

```text
SSH authentication failed:
ssh: handshake failed: EOF
```

The investigation exposed several underlying problems:

- Missing OpenSSH server components
- SSH daemon not running
- Missing Linux utilities
- DNF package-manager lock issues
- DNS and repository connectivity failures
- SSH host key changes
- Missing SSH client utilities needed for file transfer
- Nginx configuration conflicts
- Nginx process and PID-file handling

Useful commands included:

```bash
ps -ef
```

```bash
cat /proc/<PID>/status
```

```bash
cat /proc/<PID>/cmdline
```

```bash
tail -n 40 /var/log/dnf.librepo.log
```

```bash
dnf install -y openssh-server
```

```bash
ssh-keygen -R '[127.0.0.1]:2200'
```

```bash
ssh -i ./floci-ec2-key -p 2200 root@127.0.0.1
```

The troubleshooting process became an extensive Linux learning exercise involving processes, networking, package management, SSH, logs and service configuration.

## Running the project

Requirements:

- Terraform installed
- Docker Engine running
- Floci running locally
- SSH key pair generated for the lab
- Amazon Linux 2023 simulation supported by Floci

Initialise Terraform:

```bash
terraform init
```

Format and validate:

```bash
terraform fmt
terraform validate
```

Review the plan:

```bash
terraform plan
```

Apply:

```bash
terraform apply
```

Verify the Nginx response inside the simulated EC2 container:

```bash
docker exec <ec2-container-name> curl -i http://localhost
```

## Security and limitations

- This is a local simulation, not a real AWS deployment.
- The AWS provider uses test credentials for Floci.
- Never commit the SSH private key.
- Do not commit Terraform state, generated plan files or debug logs.
- SSH host-key checking was relaxed during local troubleshooting; this is not an appropriate production security configuration.
- Terraform provisioners are useful for learning and certain integration tasks, but dedicated configuration-management tools are generally preferable for more extensive server configuration.

## Key learning outcome

This project demonstrated the difference between creating infrastructure and configuring infrastructure.

Terraform created the simulated EC2 instance, established an SSH connection, transferred a configuration file and executed remote commands to configure Nginx.

The biggest lesson was that successful infrastructure automation depends on understanding the underlying operating system, networking and services.

**Next learning step:** use Terraform to create infrastructure and Ansible to configure it, separating infrastructure provisioning from configuration management.
