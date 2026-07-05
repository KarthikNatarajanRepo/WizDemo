#!/usr/bin/env bash
set -euo pipefail

sudo tee /etc/yum.repos.d/mongodb-org-8.0.repo > /dev/null <<'EOF'
[mongodb-org-8.0]
name=MongoDB Repository
baseurl=https://repo.mongodb.org/yum/amazon/2023/mongodb-org/8.0/x86_64/
gpgcheck=1
enabled=1
gpgkey=https://pgp.mongodb.com/server-8.0.asc
EOF

sudo yum install -y mongodb-org jq

sudo mv /tmp/mongod.conf /etc/mongod.conf
sudo chown root:root /etc/mongod.conf

# authorization is enabled in mongod.conf; no users exist yet in the image,
# so MongoDB's localhost exception lets the first admin user be created
# locally on first boot (done via user-data, not baked into the image).
sudo systemctl enable mongod
sudo systemctl daemon-reload
