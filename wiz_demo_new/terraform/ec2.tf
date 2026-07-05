resource "aws_instance" "mongodb" {
  ami                    = var.mongodb_ami_id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.mongo.id
  vpc_security_group_ids = [aws_security_group.mongodb.id]
  iam_instance_profile   = aws_iam_instance_profile.mongodb_instance.name
  key_name               = var.key_name

  user_data = templatefile("${path.module}/templates/user_data.sh.tpl", {
    aws_region       = var.aws_region
    admin_secret_id  = aws_secretsmanager_secret.mongo_admin.name
    app_secret_id    = aws_secretsmanager_secret.mongo_user.name
    backup_script = templatefile("${path.module}/templates/backup_to_s3.sh.tpl", {
      aws_region = var.aws_region
      secret_id  = aws_secretsmanager_secret.mongo_user.name
      bucket     = aws_s3_bucket.backups.bucket
    })
  })

  tags = { Name = "${var.project_name}-mongodb" }
}
