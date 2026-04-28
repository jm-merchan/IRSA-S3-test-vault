# ---------------------------------------------------------------------------
# EKS Cluster
# ---------------------------------------------------------------------------
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.0"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  # Expose the API server endpoint publicly so kubectl works from a laptop.
  # Restrict to specific CIDRs in production.
  cluster_endpoint_public_access  = true
  cluster_endpoint_private_access = true

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  # Enable IRSA (OpenID Connect provider for service-account token projection)
  enable_irsa = true

  # Cluster add-ons managed by EKS
  cluster_addons = {
    coredns = {
      most_recent = true
    }
    kube-proxy = {
      most_recent = true
    }
    vpc-cni = {
      most_recent = true
    }
    aws-ebs-csi-driver = {
      most_recent              = true
      service_account_role_arn = module.ebs_csi_irsa_role.iam_role_arn
    }
  }

  # ---------------------------------------------------------------------------
  # Managed node group – three t3.large nodes, one per AZ
  # t3.large: 2 vCPU / 8 GiB – sufficient for Vault + system pods
  # ---------------------------------------------------------------------------
  eks_managed_node_groups = {
    vault_nodes = {
      name = "${var.cluster_name}-nodes"

      instance_types = [var.node_instance_type]
      capacity_type  = "ON_DEMAND"

      min_size     = var.node_min_size
      max_size     = var.node_max_size
      desired_size = var.node_desired_size

      # Use the latest EKS-optimised Amazon Linux 2 AMI
      ami_type = "AL2_x86_64"

      # Root EBS volume
      block_device_mappings = {
        xvda = {
          device_name = "/dev/xvda"
          ebs = {
            volume_size           = 50
            volume_type           = "gp3"
            encrypted             = true
            delete_on_termination = true
          }
        }
      }

      # Launch nodes across all three private subnets
      subnet_ids = module.vpc.private_subnets

      labels = {
        role = "vault"
      }

      tags = {
        Project   = var.cluster_name
        ManagedBy = "terraform"
      }
    }
  }

  # Allow the node group role to manage itself (required by the module)
  enable_cluster_creator_admin_permissions = true

  tags = {
    Project   = var.cluster_name
    ManagedBy = "terraform"
  }
}

# ---------------------------------------------------------------------------
# IRSA role for the EBS CSI driver (needed to provision PersistentVolumes)
# ---------------------------------------------------------------------------
module "ebs_csi_irsa_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.39"

  role_name             = "${var.cluster_name}-ebs-csi"
  attach_ebs_csi_policy = true

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:ebs-csi-controller-sa"]
    }
  }

  tags = {
    Project   = var.cluster_name
    ManagedBy = "terraform"
  }
}
