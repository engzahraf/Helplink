output "vm_public_ip" {
  description = "Use this as DEPLOY_HOST in the Jenkins CD job"
  value       = azurerm_public_ip.vm_ip.ip_address
}

output "app_url" {
  description = "HelpLink address after the Jenkins CD job has run"
  value       = "http://${azurerm_public_ip.vm_ip.ip_address}:8081"
}

output "ssh_command" {
  description = "Connect to the VM"
  value       = "ssh -i <private-key.pem> ${azurerm_linux_virtual_machine.vm.admin_username}@${azurerm_public_ip.vm_ip.ip_address}"
}
