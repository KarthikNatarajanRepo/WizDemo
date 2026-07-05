output "mongodb_public_ip" {
  description = "SSH here: ssh -i <key>.pem ec2-user@<ip>"
  value       = aws_instance.mongodb.public_ip
}

output "mongodb_private_ip" {
  description = "Address the case-app uses to reach MongoDB (same VPC, cross-subnet)"
  value       = aws_instance.mongodb.private_ip
}

output "mongo_secret_arn" {
  description = "Application user (wizdemo_app) credentials"
  value       = aws_secretsmanager_secret.mongo_user.arn
}

output "mongo_admin_secret_arn" {
  description = "Admin/root user credentials"
  value       = aws_secretsmanager_secret.mongo_admin.arn
}

output "backup_bucket" {
  value = aws_s3_bucket.backups.bucket
}

output "backup_bucket_public_url" {
  value = "https://${aws_s3_bucket.backups.bucket}.s3.${var.aws_region}.amazonaws.com/"
}

output "ecr_repository_url" {
  description = "Push the container image here"
  value       = aws_ecr_repository.case_app.repository_url
}

output "cluster_name" {
  value = module.eks.cluster_name
}

output "configure_kubectl" {
  description = "Point kubectl at the cluster"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}

output "app_namespace" {
  value = kubernetes_namespace.app.metadata[0].name
}
