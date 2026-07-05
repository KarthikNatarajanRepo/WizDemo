# Copy to terraform.tfvars and fill in. terraform.tfvars is gitignored (*.tfvars).
#   cp terraform.tfvars.example terraform.tfvars

# --- Required ---------------------------------------------------------------

# AMI ID produced by `packer build` in ../packer
mongodb_ami_id = "ami-0a497cb23a4ab247c"

# Name of an existing EC2 key pair in aws_region, used for SSH
key_name = "wiz-demo-key"

# --- Common overrides (defaults shown; uncomment to change) -----------------

# aws_region = "us-east-1"
# azs        = ["us-east-1a", "us-east-1b"]

# Restrict SSH to your IP instead of the whole internet, e.g. "203.0.113.4/32".
# ssh_allowed_cidr = "0.0.0.0/0"

# vpc_cidr             = "10.0.0.0/16"
# public_subnet_cidrs  = ["10.0.101.0/24", "10.0.102.0/24"]  # ALB + NAT
# private_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24"]      # EKS / case-app
# mongo_subnet_cidr    = "10.0.10.0/24"                       # MongoDB

# instance_type = "t3.medium"
# node_instance_types = ["t3.large"]
