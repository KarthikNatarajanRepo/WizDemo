data "aws_iam_policy_document" "assume_ec2" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "mongodb_instance" {
  name               = "${var.project_name}-mongodb-role"
  assume_role_policy = data.aws_iam_policy_document.assume_ec2.json
}

# Scoped to only the two secrets this instance needs to read (app + admin user).
data "aws_iam_policy_document" "read_secret" {
  statement {
    actions = ["secretsmanager:GetSecretValue"]
    resources = [
      aws_secretsmanager_secret.mongo_user.arn,
      aws_secretsmanager_secret.mongo_admin.arn,
    ]
  }
}

resource "aws_iam_role_policy" "read_secret" {
  name   = "${var.project_name}-read-mongo-secret"
  role   = aws_iam_role.mongodb_instance.id
  policy = data.aws_iam_policy_document.read_secret.json
}

# Allows the backup job to upload archives to the backup bucket.
data "aws_iam_policy_document" "write_backups" {
  statement {
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.backups.arn}/*"]
  }
}

resource "aws_iam_role_policy" "write_backups" {
  name   = "${var.project_name}-write-backups"
  role   = aws_iam_role.mongodb_instance.id
  policy = data.aws_iam_policy_document.write_backups.json
}

resource "aws_iam_instance_profile" "mongodb_instance" {
  name = "${var.project_name}-mongodb-profile"
  role = aws_iam_role.mongodb_instance.name
}
