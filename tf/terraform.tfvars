vault_addresses = {
  development = "http://localhost:8201"
  production  = "http://localhost:8301"
  staging     = "http://localhost:8401"
}

vault_tokens = {
  development = "f23612cf-824d-4206-9e94-e31a6dc8ee8d"
  production  = "083672fc-4471-4ec4-9b59-a285e463a973"
  staging     = "8589E69D-0DAF-482D-BF64-88C8C17C319D"
}

vault_networks = {
  development = "vagrant_development"
  production  = "vagrant_production"
  staging     = "vagrant_staging"
}

# Per-service vault user password
vault_passwords = {
  "account-development" = "123-account-development"
  "gateway-development" = "123-gateway-development"
  "payment-development" = "123-payment-development"

  "account-production" = "123-account-production"
  "gateway-production" = "123-gateway-production"
  "payment-production" = "123-payment-production"

  "account-staging" = "123-account-staging"
  "gateway-staging" = "123-gateway-staging"
  "payment-staging" = "123-payment-staging"
}

# Per-service database password
db_passwords = {
  "account-development" = "965d3c27-9e20-4d41-91c9-61e6631870e7"
  "gateway-development" = "10350819-4802-47ac-9476-6fa781e35cfd"
  "payment-development" = "a63e8938-6d49-49ea-905d-e03a683059e7"

  "account-production" = "396e73e7-34d5-4b0a-ae1b-b128aa7f9977"
  "gateway-production" = "33fc0cc8-b0e3-4c06-8cf6-c7dce2705329"
  "payment-production" = "821462d7-47fb-402c-a22a-a58867602e39"

  # Add staging passwords when ready
  "account-staging" = "560B7ACF-370C-489A-8AF2-7C6214ED4EC3"
  "gateway-staging" = "9B625109-8D1A-4858-B6ED-58F54E39C495"
  "payment-staging" = "5C50D18D-06E5-47D7-97FF-A16F76C415D1"
}
