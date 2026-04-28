variable "aws_region" {
  description = "AWS region where all resources will be created."
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "Name of the EKS cluster and prefix for related resources."
  type        = string
  default     = "vault-eks"
}

variable "cluster_version" {
  description = "Kubernetes version for the EKS control plane."
  type        = string
  default     = "1.31"
}

# ---------------------------------------------------------------------------
# VPC
# ---------------------------------------------------------------------------
variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "List of availability zones.  Leave empty to auto-select the first three in the region."
  type        = list(string)
  default     = []
}

# ---------------------------------------------------------------------------
# Node group
# ---------------------------------------------------------------------------
variable "node_instance_type" {
  description = "EC2 instance type for worker nodes. t3.large (2 vCPU / 8 GiB) gives comfortable headroom for Vault."
  type        = string
  default     = "t3.large"
}

variable "node_desired_size" {
  description = "Desired number of worker nodes."
  type        = number
  default     = 3
}

variable "node_min_size" {
  description = "Minimum number of worker nodes."
  type        = number
  default     = 3
}

variable "node_max_size" {
  description = "Maximum number of worker nodes (allows manual scale-out)."
  type        = number
  default     = 5
}

# ---------------------------------------------------------------------------
# DNS / Vault (used in later phases)
# ---------------------------------------------------------------------------
variable "route53_zone_id" {
  description = "Optional Route 53 hosted zone ID for the Vault FQDN record. When empty, route53_zone_name is used to look up the public zone."
  type        = string
  default     = ""
}

variable "route53_zone_name" {
  description = "Public Route 53 hosted zone name for the Vault DNS record."
  type        = string
  default     = "jose-merchan.sbx.hashidemos.io"
}

variable "vault_fqdn" {
  description = "Fully-qualified domain name to alias to the public Vault load balancer. When empty, vault.<route53_zone_name> is used."
  type        = string
  default     = ""
}

variable "vault_enterprise_license" {
  description = "Vault Enterprise license string. Override via CLI or env var. When left empty, vault.hclic in the module root is used automatically if it exists."
  type        = string
  default     = ""
  sensitive   = true
}

# ---------------------------------------------------------------------------
# Resolve the effective licence: prefer the explicit variable, then fall back
# to reading vault.hclic from the module root directory.
# ---------------------------------------------------------------------------
locals {
  vault_enterprise_license = (
    var.vault_enterprise_license != ""
    ? var.vault_enterprise_license
    : fileexists("${path.module}/vault.hclic")
    ? trimspace(file("${path.module}/vault.hclic"))
    : ""
  )
}
