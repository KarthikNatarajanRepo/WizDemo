# SSH open to the internet; MongoDB reachable only from the private app subnets
# (the case-app EKS nodes) within the same VPC. No peering — same-VPC traffic is
# routed locally, so the security group is the only control needed.
resource "aws_security_group" "mongodb" {
  name        = "${var.project_name}-mongodb-sg"
  description = "SSH open to the internet; MongoDB restricted to the app subnets"
  vpc_id      = module.vpc.vpc_id

  ingress {
    description = "SSH from anywhere"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  ingress {
    description = "MongoDB from the private app subnets (case-app containers)"
    from_port   = 27017
    to_port     = 27017
    protocol    = "tcp"
    cidr_blocks = var.private_subnet_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-mongodb-sg" }
}
