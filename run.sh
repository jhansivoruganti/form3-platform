#!/usr/bin/env bash
set -euo pipefail

ENV_FILE="/vagrant/.env.vault"
if [[ ! -f "$ENV_FILE" ]]; then
  echo "ERROR: Missing $ENV_FILE – create it with VAULT_DEV_TOKEN, VAULT_PROD_TOKEN, VAULT_STAGING_TOKEN"
  exit 1
fi

# load environment
set -a
source "$ENV_FILE"
set +a

echo "=== Installing docker-compose ==="
os=$(uname -s | tr '[:upper:]' '[:lower:]')
arch=$(uname -m)
pro=$(dpkg --print-architecture)
docker_compose_version="v2.1.1"
terraform_version="1.11.4"

if ! command -v docker-compose >/dev/null 2>&1; then
  sudo curl -fsSL "https://github.com/docker/compose/releases/download/${docker_compose_version}/docker-compose-${os}-${arch}" \
    -o /usr/local/bin/docker-compose
  sudo chmod +x /usr/local/bin/docker-compose
fi

echo "=== Installing Terraform ==="
mkdir -p "$HOME/bin"
sudo apt-get update -qq
sudo apt-get install -y unzip jq >/dev/null
pushd "$HOME/bin" >/dev/null
wget -q "https://releases.hashicorp.com/terraform/${terraform_version}/terraform_${terraform_version}_linux_${pro}.zip"
unzip -qo "terraform_${terraform_version}_linux_${pro}.zip"
popd >/dev/null
export PATH="$HOME/bin:$PATH"

echo "=== Building Docker images ==="
pushd /vagrant >/dev/null
docker build ./services/account  -t form3tech-oss/platformtest-account
docker build ./services/gateway  -t form3tech-oss/platformtest-gateway
docker build ./services/payment  -t form3tech-oss/platformtest-payment
popd >/dev/null

echo "=== Starting Docker Compose ==="
pushd /vagrant >/dev/null
docker-compose up -d
popd >/dev/null

echo "=== Waiting for Vault to be ready ==="
wait_for_vault() {
  local env=$1 port=$2 retries=20
  until curl -fs "http://localhost:${port}/v1/sys/health" | grep -q '"sealed":false'; do
    echo "Vault ($env) not ready, retrying... ($retries left)"
    sleep 5
    ((retries--))
    if [[ $retries -eq 0 ]]; then
      echo "Vault ($env) failed to start"
      exit 1
    fi
  done
  echo "Vault ($env) is ready"
}
wait_for_vault development 8201
wait_for_vault production  8301
wait_for_vault staging     8401

echo "=== Installing Vault CLI ==="
VAULT_VERSION="1.19.0"
if ! command -v vault >/dev/null 2>&1; then
  curl -sLo vault.zip "https://releases.hashicorp.com/vault/${VAULT_VERSION}/vault_${VAULT_VERSION}_linux_amd64.zip"
  sudo unzip -o vault.zip -d /usr/local/bin/
  rm vault.zip
fi

echo "=== Enabling userpass auth ==="
enable_userpass() {
  local env=$1 port=$2 token=$3
  if curl -fsS -H "X-Vault-Token: $token" "http://localhost:$port/v1/sys/auth" \
    | jq -e 'has("userpass/")' >/dev/null; then
    echo "userpass already enabled on $env"
  else
    curl -fsS -H "X-Vault-Token: $token" -H "Content-Type: application/json" \
      -X POST -d '{"type":"userpass"}' \
      "http://localhost:$port/v1/sys/auth/userpass" >/dev/null
    echo "userpass enabled on $env"
  fi
}
enable_userpass development 8201 "$VAULT_DEV_TOKEN"
enable_userpass production  8301 "$VAULT_PROD_TOKEN"
enable_userpass staging     8401 "$VAULT_STAGING_TOKEN"

echo "=== Applying Terraform configuration ==="
pushd /vagrant/tf >/dev/null
terraform init -upgrade -input=false
terraform apply -auto-approve
popd >/dev/null

echo "=== All done ==="
