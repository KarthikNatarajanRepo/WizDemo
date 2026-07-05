module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.8"

  name = "${var.project_name}-vpc"
  cidr = var.vpc_cidr

  azs             = var.azs
  public_subnets  = var.public_subnet_cidrs  # ALB + NAT
  private_subnets = var.private_subnet_cidrs # EKS worker nodes (case-app)

  # NAT lets the private worker nodes pull images from ECR and reach the EKS
  # control plane / AWS APIs without being publicly reachable.
  enable_nat_gateway   = true
  single_nat_gateway   = true
  enable_dns_hostnames = true

  # Tags the AWS Load Balancer Controller needs for subnet auto-discovery.
  public_subnet_tags = {
    "kubernetes.io/role/elb"                    = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  }
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb"           = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  }
}

# --- Dedicated MongoDB subnet (public, its own subnet in the SAME VPC) -------
# Kept separate from the ALB public subnets and untagged for k8s so the load
# balancer controller never places anything here. Public routing gives it the
# internet-reachable SSH required. Cross-subnet reachability to the private app
# subnets is automatic via the VPC's local route — no peering needed.

resource "aws_subnet" "mongo" {
  vpc_id                  = module.vpc.vpc_id
  cidr_block              = var.mongo_subnet_cidr
  availability_zone       = var.azs[0]
  map_public_ip_on_launch = true

  tags = { Name = "${var.project_name}-mongo-subnet" }
}

resource "aws_route_table" "mongo" {
  vpc_id = module.vpc.vpc_id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = module.vpc.igw_id
  }

  tags = { Name = "${var.project_name}-mongo-rt" }
}

resource "aws_route_table_association" "mongo" {
  subnet_id      = aws_subnet.mongo.id
  route_table_id = aws_route_table.mongo.id
}
