# Azure Zero-Public-Exposure PaaS Architecture (Terraform)

![Azure](https://img.shields.io/badge/Microsoft_Azure-Zero_Public_Access-0078D4?style=for-the-badge&logo=microsoftazure&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-Private_Endpoints-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)

Reference Terraform blueprint securing **Azure PaaS & Data Services** exclusively behind **Private Endpoints** and **Private DNS Zones** with **public network access disabled**.

## Services Secured
- **Azure Key Vault** — RBAC authorization, purge protection, soft delete, Private Endpoint
- **Azure Storage Account** — TLS 1.2+, ZRS, nested public access disabled
- **Azure Container Registry (ACR)** — Premium SKU, admin disabled, public access disabled
- **Azure SQL pattern** — Ready to extend inside the dedicated `snet-private-endpoints` subnet
- **Private DNS Zones** — VNet-linked private name resolution

```text
App / VMSS Subnet ──► Private Endpoint Subnet ──► Private Link ──► Key Vault / ACR / Storage / SQL
                             ▲
                    Private DNS Zones (privatelink.*)
                  [Public Network Access: DISABLED]
```

> Maintained by **Vijay Kumar** — DevSecOps Engineer & Azure Cloud Architect | [LinkedIn](https://www.linkedin.com/in/vijay-kumar-hwl)