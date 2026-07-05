# Terraform owns the app namespace and the MongoDB connection Secret so the
# credentials, private IP, and authSource are always correct — no hand-editing.
# The rest of the app (ServiceAccount, Deployment, Service, Ingress) is applied
# from ../k8s with kubectl.

resource "kubernetes_namespace" "app" {
  metadata {
    name = var.app_namespace
    labels = {
      "app.kubernetes.io/part-of" = var.project_name
    }
  }
}

resource "kubernetes_secret" "mongodb" {
  metadata {
    name      = "case-app-mongodb"
    namespace = kubernetes_namespace.app.metadata[0].name
  }

  # MongoDB is reached at its PRIVATE IP within the same VPC (cross-subnet, local
  # routing). authSource matches the database the user is created in (user
  # creation in user_data runs `use <db>; db.createUser(...)`).
  data = {
    "mongodb-uri" = format(
      "mongodb://%s:%s@%s:27017/%s?authSource=%s",
      var.mongo_username,
      random_password.mongo_user.result,
      aws_instance.mongodb.private_ip,
      var.mongo_db_name,
      var.mongo_db_name,
    )
  }

  type = "Opaque"
}
