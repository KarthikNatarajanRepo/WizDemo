variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "project_name" {
  type    = string
  default = "wizdemonew"
}

# --- Networking (single VPC) ------------------------------------------------

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

# Two AZs are required for EKS and the ALB.
variable "azs" {
  type    = list(string)
  default = ["us-east-1a", "us-east-1b"]
}

# Public subnets host the internet-facing ALB and the NAT gateway.
variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.101.0/24", "10.0.102.0/24"]
}

# Private subnets host the EKS worker nodes running the case-app container.
variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.1.0/24", "10.0.2.0/24"]
}

# Dedicated subnet for the MongoDB instance. Public so SSH is reachable from the
# internet (external access requirement). Separate from the app subnets.
variable "mongo_subnet_cidr" {
  type    = string
  default = "10.0.10.0/24"
}

variable "ssh_allowed_cidr" {
  description = "CIDR allowed to SSH into the MongoDB instance. 0.0.0.0/0 = open to the internet, per requirement."
  type        = string
  default     = "0.0.0.0/0"
}

# --- MongoDB EC2 ------------------------------------------------------------

variable "instance_type" {
  type    = string
  default = "t3.medium"
}

variable "key_name" {
  description = "Existing EC2 key pair name used for SSH access"
  type        = string
}

variable "mongodb_ami_id" {
  description = "AMI ID produced by the Packer build in ../packer"
  type        = string
}

variable "mongo_db_name" {
  type    = string
  default = "wizdemo"
}

variable "mongo_username" {
  type    = string
  default = "wizdemo_app"
}

variable "mongo_user_roles" {
  description = "Roles granted to the application MongoDB user, scoped to mongo_db_name"
  type        = list(string)
  default     = ["readWrite"]
}

variable "mongo_admin_username" {
  description = "Root/admin MongoDB user (created in the admin database)"
  type        = string
  default     = "wizadmin"
}

variable "mongo_admin_roles" {
  description = "Roles for the admin user, granted on the admin database"
  type        = list(string)
  default     = ["root"]
}

# --- EKS / container --------------------------------------------------------

variable "cluster_name" {
  type    = string
  default = "wizdemonew-eks"
}

variable "kubernetes_version" {
  type    = string
  default = "1.30"
}

variable "node_instance_types" {
  type    = list(string)
  default = ["t3.large"]
}

variable "node_desired_size" {
  type    = number
  default = 2
}

variable "ecr_repo_name" {
  type    = string
  default = "wizdemonew-case-app"
}

variable "app_namespace" {
  description = "Kubernetes namespace for the case-app (namespace + Mongo secret are created by this stack)"
  type        = string
  default     = "case-app"
}
