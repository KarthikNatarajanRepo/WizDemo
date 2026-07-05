module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.8"

  cluster_name    = var.cluster_name
  cluster_version = var.kubernetes_version

  # Public API endpoint so kubectl works from your workstation.
  # Worker nodes stay in the private subnets regardless.
  cluster_endpoint_public_access = true

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  enable_cluster_creator_admin_permissions = true

  eks_managed_node_groups = {
    default = {
      # case-app containers run here — a different subnet from MongoDB, same VPC.
      subnet_ids     = module.vpc.private_subnets
      instance_types = var.node_instance_types
      desired_size   = var.node_desired_size
      min_size       = 1
      max_size       = 3
    }
  }

  tags = {
    Project = var.project_name
  }
}
