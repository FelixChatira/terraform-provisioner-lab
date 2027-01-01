output "instance_id" {
  description = "ID of the simulated EC2 instance"
  value       = aws_instance.web.id
}

output "ansible_inventory" {
  description = "Ansible inventory for the provisioned EC2 instance"

  value = <<-EOT
[webservers]
web1 ansible_host=127.0.0.1 ansible_port=2200 ansible_user=root ansible_ssh_private_key_file=${abspath("${path.module}/floci-ec2-key")} ansible_python_interpreter=/usr/bin/python3.9
EOT
}
