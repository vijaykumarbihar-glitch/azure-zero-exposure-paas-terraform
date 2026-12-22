# Zero-Public-Exposure Azure PaaS — Basic to Advanced Complete Notes

> Everything you need to understand, build, and troubleshoot **Private Endpoints, Private Link, Private DNS Zones, Key Vault, ACR, Storage, and Azure SQL** with **zero public internet exposure**.

---

## 🟢 Level 1: BASIC (Public vs Private Access)

### 1.1 The Problem with Default PaaS Resources
By default, Azure Storage, Key Vault, ACR, and SQL expose a **public FQDN** (`*.vault.azure.net`, `*.database.windows.net`) reachable over the public internet (protected only by credentials/firewall rules).

### 1.2 Service Endpoint vs Private Endpoint (Most Asked Interview Question!)
| Feature | Service Endpoint | Private Endpoint (Recommended) |
| :--- | :--- | :--- |
| IP assigned | Still uses **public IP** | Gets a **private IP from your VNet** |
| Traffic path | Microsoft backbone (subnet route) | Microsoft backbone (Private Link NIC) |
| On-premises access | **No** (subnet only) | **Yes** (over ExpressRoute / VPN) |
| Data exfiltration protection | Weak (accesses any storage acct in region) | **Strong** (locks to one specific resource!) |
| DNS change needed | No | Yes (`privatelink.*` Private DNS Zone) |

---

## 🟡 Level 2: INTERMEDIATE (DNS, Zones & Hardening)

### 2.1 How Private Endpoint DNS Works (Step-by-Step)
```text
Client VM (10.50.0.10) queries: kv-ent-01.vaultcore.azure.net
  │
  ▼
Azure DNS (168.63.129.16) returns CNAME: kv-ent-01.privatelink.vaultcore.azure.net
  │
  ▼
Linked Private DNS Zone (privatelink.vaultcore.azure.net) resolves A record: 10.50.1.4
  │
  ▼
Traffic goes privately inside VNet → Private Endpoint NIC (10.50.1.4) → Key Vault!
```

### 2.2 Master Table of Azure Private DNS Zones
| Azure Service | Subresource Name | Private DNS Zone |
| :--- | :--- | :--- |
| Key Vault | `vault` | `privatelink.vaultcore.azure.net` |
| Storage — Blob | `blob` | `privatelink.blob.core.windows.net` |
| Storage — File | `file` | `privatelink.file.core.windows.net` |
| Storage — Queue | `queue` | `privatelink.queue.core.windows.net` |
| Storage — Table | `table` | `privatelink.table.core.windows.net` |
| Container Registry (ACR) | `registry` | `privatelink.azurecr.io` |
| Azure SQL Server | `sqlServer` | `privatelink.database.windows.net` |

### 2.3 Service-by-Service Hardening Checklist
- **Key Vault**: `enable_rbac_authorization = true`, `soft_delete_retention_days = 30`, `purge_protection_enabled = true`, `public_network_access_enabled = false`.
- **Storage Account**: `min_tls_version = "TLS1_2"`, `allow_nested_items_to_be_public = false`, `public_network_access_enabled = false`, use `ZRS` or `GRS` for Prod.
- **ACR**: `sku = "Premium"` (Private Link requires Premium), `admin_enabled = false`, pull via Managed Identity (`AcrPull` role).
- **Azure SQL**: Entra ID-only auth, TDE encryption, auditing to Log Analytics, `public_network_access_enabled = false`.

---

## 🔴 Level 3: ADVANCED (Enterprise Hub DNS, Hybrid & Troubleshooting)

### 3.1 Centralizing Private DNS in Hub-and-Spoke
**Anti-pattern**: Creating duplicate `privatelink.vaultcore.azure.net` zones in 40 different spoke subscriptions!  
**Best Practice**:
1. Create **one central set** of `privatelink.*` zones in the **Connectivity/Hub subscription**.
2. Link all Spoke VNets to the central zones.
3. Enforce auto-registration with **Azure Policy (`DeployIfNotExists`)** whenever a developer creates a Private Endpoint (`private_dns_zone_group`).

### 3.2 On-Premises Hybrid Resolution
On-premises DNS servers cannot query Azure Private DNS Zones directly. Solve it with:
- **Azure DNS Private Resolver** in the Hub VNet:
  - **Inbound Endpoint**: On-prem DNS forwards `*.privatelink.*` / `*.azure.net` queries to this private IP.
  - **Outbound Endpoint**: Azure resolves internal on-prem corporate domain names.

### 3.3 Avoiding Common Gotchas
- **Subnet sizing**: Private Endpoints consume **1 private IP each**; plan `/24` or `/25` dedicated `snet-private-endpoints` subnets.
- **NSG rules on PE subnet**: Remember `private_endpoint_network_policies = "Enabled"` when applying NSG/UDR controls to Private Endpoint traffic.
- **CI/CD lockout**: Once `public_network_access_enabled = false` is turned on, GitHub-hosted / MS-hosted public agents can no longer push secrets or Terraform state! Plan **self-hosted runners** inside the VNet first.

### 3.4 Fast Troubleshooting Runbook
```bash
# 1. Check DNS resolution (MUST return 10.x.x.x private IP)
nslookup stexample.blob.core.windows.net
dig kv-example.vaultcore.azure.net

# 2. Check TCP 443 reachability to Private Endpoint IP
nc -zv 10.50.1.4 443
# PowerShell:
Test-NetConnection -ComputerName kv-example.vaultcore.azure.net -Port 443

# 3. Verify Azure Private Endpoint connection state = Approved
az network private-endpoint show --name pe-keyvault -g rg-paas --query "privateLinkServiceConnections[0].privateLinkServiceConnectionState"
```
| Symptom | Likely Cause | Fix |
| :--- | :--- | :--- |
| Resolves to public IP | Missing Private DNS VNet link or DNS Zone Group | Link zone to VNet + check `private_dns_zone_group` |
| Resolves to private IP, timeout | NSG / Firewall blocking TCP 443 or UDR loop | Allow TCP 443 to PE subnet CIDR |
| `403 Forbidden` over private IP | RBAC role missing (or Key Vault firewall / auth mismatch) | Assign data-plane RBAC (`Key Vault Secrets User`, `Storage Blob Data Contributor`) |