packer {
  required_plugins {
    amazon = {
      version = ">= 1.3.1"
      source  = "github.com/hashicorp/amazon"
    }
  }
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "instance_type" {
  type    = string
  default = "t3.medium"
}

variable "ami_name" {
  type    = string
  default = "wiz-demo-mongodb-8-0"
}

source "amazon-ebs" "mongodb" {
  region           = var.region
  instance_type    = var.instance_type
  ami_name         = "${var.ami_name}-{{timestamp}}"
  ami_description  = "Amazon Linux 2023 with MongoDB 8.0 pre-installed for wiz_demo"
  ssh_username     = "ec2-user"

  source_ami_filter {
    filters = {
      name                = "al2023-ami-*-x86_64"
      root-device-type    = "ebs"
      virtualization-type = "hvm"
    }
    owners      = ["137112412989"] # Amazon
    most_recent = true
  }

   launch_block_device_mappings {
    device_name           = "/dev/xvda"
    volume_size           = 20
    volume_type           = "gp3"
    delete_on_termination = true
  }

  tags = {
    Project = "wiz_demo"
    Name    = var.ami_name
  }
}

build {
  name    = "mongodb-8-0"
  sources = ["source.amazon-ebs.mongodb"]

  provisioner "file" {
    source      = "scripts/mongod.conf"
    destination = "/tmp/mongod.conf"
  }

  provisioner "shell" {
    script = "scripts/install_mongodb.sh"
  }
}
