# Zero-Public-Exposure Azure PaaS — Security Notes

## 1. Core Design Principle
Never expose data-tier or secret-tier PaaS resources to the public internet. Always combine:
- `public_network_access_enabled = false`
- Dedicated **Private Endpoint** subnet
- **Private DNS Zone** (`privatelink.*`) linked to consuming VNets
- **RBAC** authorization instead of shared access keys / admin accounts

## 2. Common Private DNS Zone Names
| Service | Private DNS Zone |
| :--- | :--- |
| Azure Key Vault | `privatelink.vaultcore.azure.net` |
| Azure Storage (Blob) | `privatelink.blob.core.windows.net` |
| Azure Container Registry | `privatelink.azurecr.io` |
| Azure SQL Database | `privatelink.database.windows.net` |

## 3. Hardening Checklist
- **Key Vault**: Enable RBAC, soft delete (`30+` days), purge protection.
- **Storage Account**: Enforce `TLS1_2`, disable nested public items, use `ZRS` / `GRS` based on RPO.
- **ACR**: Use `Premium` SKU (required for Private Link), `admin_enabled = false`, pull via Managed Identity.
- **SQL**: Use Entra ID authentication, auditing to Log Analytics, Private Endpoint only.

## 4. Troubleshooting Private Endpoint DNS
```bash
nslookup kv-example.vaultcore.azure.net
# Should return a PRIVATE 10.x.x.x IP, NOT a public IP!
```
If it resolves to a public IP, check the **Private DNS Zone Virtual Network Link** and **Private DNS Zone Group**.