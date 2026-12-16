import {
  to = azurerm_ssh_public_key.vm_key
  id = "/subscriptions/72d08157-4a82-4351-9e1a-c32f18e00d5b/resourceGroups/rg-helplink/providers/Microsoft.Compute/sshPublicKeys/DevOps-VM_key"
}

import {
  to = azurerm_public_ip.vm_ip
  id = "/subscriptions/72d08157-4a82-4351-9e1a-c32f18e00d5b/resourceGroups/rg-helplink/providers/Microsoft.Network/publicIPAddresses/DevOps-VM-ip"
}

import {
  to = azurerm_network_security_group.vm_nsg
  id = "/subscriptions/72d08157-4a82-4351-9e1a-c32f18e00d5b/resourceGroups/rg-helplink/providers/Microsoft.Network/networkSecurityGroups/DevOps-VM-nsg"
}

import {
  to = azurerm_virtual_network.vm_vnet
  id = "/subscriptions/72d08157-4a82-4351-9e1a-c32f18e00d5b/resourceGroups/rg-helplink/providers/Microsoft.Network/virtualNetworks/vnet-indiasouthcentral-1"
}

import {
  to = azurerm_network_interface.vm_nic
  id = "/subscriptions/72d08157-4a82-4351-9e1a-c32f18e00d5b/resourceGroups/rg-helplink/providers/Microsoft.Network/networkInterfaces/devops-vm800"
}

import {
  to = azurerm_linux_virtual_machine.vm
  id = "/subscriptions/72d08157-4a82-4351-9e1a-c32f18e00d5b/resourceGroups/rg-helplink/providers/Microsoft.Compute/virtualMachines/DevOps-VM"
}
import {
  to = azurerm_subnet.vm_subnet
  id = "/subscriptions/72d08157-4a82-4351-9e1a-c32f18e00d5b/resourceGroups/rg-helplink/providers/Microsoft.Network/virtualNetworks/vnet-indiasouthcentral-1/subnets/snet-indiasouthcentral-1"
}
import {
  to = azurerm_network_interface_security_group_association.vm_nic_nsg

  id = "/subscriptions/72d08157-4a82-4351-9e1a-c32f18e00d5b/resourceGroups/rg-helplink/providers/Microsoft.Network/networkInterfaces/devops-vm800|/subscriptions/72d08157-4a82-4351-9e1a-c32f18e00d5b/resourceGroups/rg-helplink/providers/Microsoft.Network/networkSecurityGroups/DevOps-VM-nsg"
}