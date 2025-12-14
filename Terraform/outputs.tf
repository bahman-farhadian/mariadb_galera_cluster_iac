output "vpc_id" {
  description = "ID of the VPC"
  value       = abrha_vpc.main.id
}

output "vm_ids" {
  description = "IDs of the created VMs"
  value       = abrha_vm.mariadb[*].id
}

output "vm_names" {
  description = "Names of the created VMs"
  value       = abrha_vm.mariadb[*].name
}

output "vm_ips" {
  description = "IP addresses of the created VMs"
  value       = abrha_vm.mariadb[*].ipv4_address
  depends_on  = [time_sleep.wait_10s]
}

output "vm_private_ips" {
  description = "IP addresses of the created VMs"
  value       = abrha_vm.mariadb[*].ipv4_address_private
  depends_on  = [time_sleep.wait_10s]
}
