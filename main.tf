terraform {
  required_version = ">= 1.6.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
}

data "azurerm_client_config" "current" {}

resource "azurerm_resource_group" "paas" {
  name     = "rg-${var.prefix}-zero-exposure-paas"
  location = var.location
  tags     = var.tags
}

resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-${var.prefix}-paas"
  location            = azurerm_resource_group.paas.location
  resource_group_name = azurerm_resource_group.paas.name
  address_space       = ["10.50.0.0/22"]
  tags                = var.tags
}

resource "azurerm_subnet" "pe" {
  name                              = "snet-private-endpoints"
  resource_group_name               = azurerm_resource_group.paas.name
  virtual_network_name              = azurerm_virtual_network.vnet.name
  address_prefixes                  = ["10.50.1.0/24"]
  private_endpoint_network_policies = "Enabled"
}

resource "azurerm_key_vault" "kv" {
  name                          = "kv-${var.prefix}-sec-01"
  location                      = azurerm_resource_group.paas.location
  resource_group_name           = azurerm_resource_group.paas.name
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  sku_name                      = "standard"
  enable_rbac_authorization     = true
  purge_protection_enabled      = true
  soft_delete_retention_days    = 30
  public_network_access_enabled = false
  tags                          = var.tags
}

resource "azurerm_storage_account" "sa" {
  name                            = "st${var.prefix}sec01"
  resource_group_name             = azurerm_resource_group.paas.name
  location                        = azurerm_resource_group.paas.location
  account_tier                    = "Standard"
  account_replication_type        = "ZRS"
  min_tls_version                 = "TLS1_2"
  public_network_access_enabled   = false
  allow_nested_items_to_be_public = false
  tags                            = var.tags
}

resource "azurerm_container_registry" "acr" {
  name                          = "acr${var.prefix}sec01"
  resource_group_name           = azurerm_resource_group.paas.name
  location                      = azurerm_resource_group.paas.location
  sku                           = "Premium"
  admin_enabled                 = false
  public_network_access_enabled = false
  tags                          = var.tags
}

resource "azurerm_private_dns_zone" "kv_dns" {
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = azurerm_resource_group.paas.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "kv_link" {
  name                  = "link-kv-vnet"
  resource_group_name   = azurerm_resource_group.paas.name
  private_dns_zone_name = azurerm_private_dns_zone.kv_dns.name
  virtual_network_id    = azurerm_virtual_network.vnet.id
}

resource "azurerm_private_endpoint" "kv_pe" {
  name                = "pe-keyvault"
  location            = azurerm_resource_group.paas.location
  resource_group_name = azurerm_resource_group.paas.name
  subnet_id           = azurerm_subnet.pe.id
  tags                = var.tags

  private_service_connection {
    name                           = "psc-keyvault"
    private_connection_resource_id = azurerm_key_vault.kv.id
    is_manual_connection           = false
    subresource_names              = ["vault"]
  }

  private_dns_zone_group {
    name                 = "pdzg-keyvault"
    private_dns_zone_ids = [azurerm_private_dns_zone.kv_dns.id]
  }
}