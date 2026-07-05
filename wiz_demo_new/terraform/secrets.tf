# --- Application user (readWrite on the app database) -----------------------
resource "random_password" "mongo_user" {
  length  = 24
  special = false
}

resource "aws_secretsmanager_secret" "mongo_user" {
  name        = "${var.project_name}/mongodb/${var.mongo_username}"
  description = "Credentials for the ${var.mongo_username} MongoDB user (${var.project_name})"
}

resource "aws_secretsmanager_secret_version" "mongo_user" {
  secret_id = aws_secretsmanager_secret.mongo_user.id
  secret_string = jsonencode({
    username = var.mongo_username
    password = random_password.mongo_user.result
    database = var.mongo_db_name
    roles    = var.mongo_user_roles
  })
}

# --- Admin/root user (root role on the admin database) ----------------------
resource "random_password" "mongo_admin" {
  length  = 24
  special = false
}

resource "aws_secretsmanager_secret" "mongo_admin" {
  name        = "${var.project_name}/mongodb/${var.mongo_admin_username}"
  description = "Root credentials for the ${var.mongo_admin_username} MongoDB user (${var.project_name})"
}

resource "aws_secretsmanager_secret_version" "mongo_admin" {
  secret_id = aws_secretsmanager_secret.mongo_admin.id
  secret_string = jsonencode({
    username = var.mongo_admin_username
    password = random_password.mongo_admin.result
    database = "admin"
    roles    = var.mongo_admin_roles
  })
}
