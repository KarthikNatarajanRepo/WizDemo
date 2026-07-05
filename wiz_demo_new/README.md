# wiz_demo_new

Same demo as `wiz_demo`, re-architected into a **single VPC**. MongoDB and the
case-app container live in different subnets of the same VPC, so the app reaches
the database over the VPC's local routing — **no VPC peering**. External access is
unchanged (public SSH to MongoDB, internet-facing ALB to the app, public S3 backups).

## What changed vs. wiz_demo

| | wiz_demo | wiz_demo_new |
|---|---|---|
| VPCs | 2 (Mongo VPC + EKS VPC), peered | **1 VPC** |
| App → DB reachability | VPC peering + routes + cross-stack vars | same-VPC local route + one SG rule |
| Terraform stacks | 2 (`terraform/` + `case-app/infra/`) | **1 unified stack** |
| Mongo k8s Secret | hand-edited placeholder | **created by Terraform** (correct IP + creds) |

## Topology (one VPC, `10.0.0.0/16`)

```
                internet
              /          \
        SSH :22        HTTP :80
           |               |
  ┌──────────────┐   ┌──────────────────────────┐
  │ mongo subnet │   │ public subnets (2 AZs)    │
  │ 10.0.10.0/24 │   │ 10.0.101/102 — ALB + NAT  │
  │  MongoDB EC2 │   └──────────────────────────┘
  └──────┬───────┘                │
         │ 27017 (SG: only from private CIDRs)
         │                        │ targets
  ┌──────┴───────────────────────┴──────────────┐
  │ private subnets (2 AZs) 10.0.1/2.0/24        │
  │   EKS worker nodes → case-app pods           │
  └──────────────────────────────────────────────┘
   app → mongo private IP, same VPC, local route
```

## Layout

```
packer/       MongoDB 8.0 AMI (Amazon Linux 2023)
app/          Spring Boot CaseApplication + Dockerfile
k8s/          ServiceAccount+cluster-admin, Deployment, Service, Ingress
terraform/    ONE stack: VPC, MongoDB, S3, Secrets Manager, ECR, EKS, ALB
              controller, and the app namespace + Mongo Secret
```

## ⚠️ Intentional misconfigurations (CNAPP demo — do not ship)

1. **cluster-admin** on an internet-exposed pod (`k8s/10-serviceaccount.yaml`).
2. **Internet-facing ALB** publishing the app (`k8s/50-ingress.yaml`).
3. **Public-read + public-list S3** backup bucket (`terraform/s3.tf`) — database dumps world-readable.
4. **Public SSH** on MongoDB (`ssh_allowed_cidr = 0.0.0.0/0`).

## Deploy

### 1. Build the AMI
```bash
cd packer
packer init mongodb.pkr.hcl && packer build mongodb.pkr.hcl   # note the ami-...
```

### 2. Provision everything (one apply)
```bash
cd ../terraform
cp terraform.tfvars.example terraform.tfvars   # set mongodb_ami_id + key_name
terraform init
terraform apply
```
This stands up the VPC, MongoDB (which creates the DB user on first boot), the S3
backup bucket, ECR, the EKS cluster + nodes, the ALB controller, and the `case-app`
namespace + `case-app-mongodb` Secret (with the correct private IP and credentials).

```bash
export ECR_URL=$(terraform output -raw ecr_repository_url)
export AWS_REGION=$(terraform output -raw configure_kubectl | awk '{print $5}')
$(terraform output -raw configure_kubectl)     # point kubectl at the cluster
```

### 3. Build & push the image
Build for **linux/amd64** (the nodes are x86_64) — important if you're on an Apple Silicon Mac:
```bash
cd ../app
aws ecr get-login-password --region "$AWS_REGION" \
  | docker login --username AWS --password-stdin "${ECR_URL%/*}"
docker buildx build --platform linux/amd64 -t "$ECR_URL:1.0.0" --push .
```

### 4. Deploy the app
```bash
cd ..
sed -i '' "s#REPLACE_WITH_ECR_IMAGE_URI#$ECR_URL:1.0.0#" k8s/30-deployment.yaml
kubectl apply -f k8s/          # namespace + Mongo Secret already exist (from Terraform)
```

### 5. Get the public URL
```bash
kubectl get ingress case-app -n case-app \
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```
Open it (ALB takes 1–2 min), submit the form, and you get a `CASE-YYYY-XXXXXXXX`
confirmation — written to MongoDB in the other subnet.

## MongoDB users

Two users are created on first boot (bootstrap in `terraform/templates/user_data.sh.tpl`),
each with credentials in its own Secrets Manager secret:

| User | DB | Roles | Secret output |
|---|---|---|---|
| `wizdemo_app` | `wizdemo` | `readWrite` | `mongo_secret_arn` |
| `wizadmin` | `admin` | `root` | `mongo_admin_secret_arn` |

The admin is created first via MongoDB's localhost exception, then used to create
the app user. Retrieve either:

```bash
aws secretsmanager get-secret-value \
  --secret-id "$(terraform output -raw mongo_admin_secret_arn)" \
  --query SecretString --output text | jq .
```

Log in as root (from the instance or any host in the VPC):
```bash
mongosh "mongodb://wizadmin:<password>@<mongo-ip>:27017/admin?authSource=admin"
```

## Teardown
```bash
kubectl delete -f k8s/          # removes the Ingress → ALB first
cd terraform && terraform destroy
aws ec2 deregister-image --image-id ami-xxxxxxxx   # AMI/snapshot aren't TF-managed
```
Delete the Ingress before `terraform destroy` so the controller removes the ALB;
otherwise the VPC won't delete cleanly.
