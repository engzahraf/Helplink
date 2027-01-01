
resource "azurerm_network_interface" "vm_nic" {
  name                = "devops-vm800"
  location            = data.azurerm_resource_group.helplink.location
  resource_group_name = data.azurerm_resource_group.helplink.name

  accelerated_networking_enabled = true
  ip_forwarding_enabled          = false

  ip_configuration {
    name                          = "ipconfig1"
    primary                       = true
    private_ip_address_allocation = "Dynamic"
    private_ip_address_version    = "IPv4"
    subnet_id                     = azurerm_subnet.vm_subnet.id
    public_ip_address_id          = azurerm_public_ip.vm_ip.id
  }

  tags = {
    Environment = "learning"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_public_ip" "vm_ip" {
  name                = "DevOps-VM-ip"
  location            = data.azurerm_resource_group.helplink.location
  resource_group_name = data.azurerm_resource_group.helplink.name

  allocation_method = "Static"
  sku               = "Standard"
  sku_tier          = "Regional"
  ip_version        = "IPv4"

  idle_timeout_in_minutes = 4

  tags = {
    Environment = "learning"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_virtual_network" "vm_vnet" {
  name                = "vnet-indiasouthcentral-1"
  location            = data.azurerm_resource_group.helplink.location
  resource_group_name = data.azurerm_resource_group.helplink.name

  address_space = ["172.16.0.0/16"]



  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_ssh_public_key" "vm_key" {
  name                = "DevOps-VM_key"
  location            = data.azurerm_resource_group.helplink.location
  resource_group_name = data.azurerm_resource_group.helplink.name

  public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQDYzXxGPGE7FMnaYDJtXFe3AEo7J7ZavaOJJ1B5wGSTdhkjnnGHtGKVKsbsjpJmq4OndEEsMUhS+kSPGNcAlDm5otfj542MIoiy4+yS1J6I5yI2d9SXE8badKhiB2ZLTGcD8Qvo2SMzvVf+0AIALVP0EEkDqULbMz5AXQJhqKGrVfuYrIS6SaFxxD5aJe3tyXROMCcT6LFo7pHv060qbTL7cC9CHaJr4csx3TTgjBFvs+/sh2i2kzNSYIvMKgKz9o4SJH/jN+upa8EF0goaST7ECCgMmQL+dGNk21f/kC1CWP7BEDd20tXi8yEwzvyk6/6kTpJb7L3j5cK6nkIOeY6bNtj1sKmjRvcsPO1YVvD52p9Pa+64ycF4XFiGY9bMWXrYU8R/4tVqEouRcGAflQIT3ibFUPzmS41EjiXErHfkP7jrvgmi/GrlIsXvk2rnY5IqhkL0aaeHZMb6WC5fmVHNsrg2vL8BGqx2mc449IjfQIh1yIudijbCl1kE33HIUFU= generated-by-azure"
}

resource "azurerm_network_security_group" "vm_nsg" {
  name                = "DevOps-VM-nsg"
  location            = data.azurerm_resource_group.helplink.location
  resource_group_name = data.azurerm_resource_group.helplink.name

  security_rule {
    name                       = "SSH"
    priority                   = 300
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # The HelpLink frontend, published by Jenkinsfile.cd
  security_rule {
    name                       = "HelpLink-Web"
    priority                   = 310
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "8081"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = {
    Environment = "learning"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_linux_virtual_machine" "vm" {
  name                = "DevOps-VM"
  computer_name       = "DevOps-VM"
  resource_group_name = data.azurerm_resource_group.helplink.name
  location            = data.azurerm_resource_group.helplink.location
  size                = "Standard_B2s_v2"

  admin_username                  = "azureuser"
  disable_password_authentication = true

  network_interface_ids = [
    azurerm_network_interface.vm_nic.id
  ]


  additional_capabilities {
    hibernation_enabled = false
    ultra_ssd_enabled   = false
  }

  boot_diagnostics {}

  admin_ssh_key {
    username   = "azureuser"
    public_key = azurerm_ssh_public_key.vm_key.public_key
  }

  os_disk {
    name                 = "DevOps-VM_disk1_328f0ce588fc46c088cd8505f813db02"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = 30
  }

  source_image_reference {
    publisher = "canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  secure_boot_enabled = false
  vtpm_enabled        = false

  tags = {
    Environment = "learning"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_subnet" "vm_subnet" {
  name                 = "snet-indiasouthcentral-1"
  resource_group_name  = data.azurerm_resource_group.helplink.name
  virtual_network_name = azurerm_virtual_network.vm_vnet.name
  address_prefixes     = ["172.16.0.0/24"]

  default_outbound_access_enabled   = true
  private_endpoint_network_policies = "Disabled"
}

resource "azurerm_network_interface_security_group_association" "vm_nic_nsg" {
  network_interface_id      = azurerm_network_interface.vm_nic.id
  network_security_group_id = azurerm_network_security_group.vm_nsg.id
}
