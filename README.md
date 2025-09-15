# Form3 Platform Interview

Platform engineers at Form3 build highly available distributed systems using infrastructure as code. Our take home test is designed to evaluate real world activities that are involved with this role. We recognise that this may not be as mentally challenging and may take longer to implement than some algorithmic tests that are often seen in interview exercises. Our approach however helps ensure that you will be working with a team of engineers with the necessary practical skills for the role (as well as a diverse range of technical wizardry).


## 🧪 Sample application
The sample application consists of four services:

```
┌─────────────┐     ┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│             │     │              │    │              │    │              │
│   payment   │     │   account    │    │   gateway    │    │   frontend   │
│             │     │              │    │              │    │              │
└─────────┬───┘     └──────┬───────┘    └──────┬───────┘    └──────────────┘
          │                │                   │
          │                │                   │
          │                ▼                   │
          │         ┌──────────────┐           │
          │         │              │           │
          └────────►│    vault     │◄──────────┘
                    │              │
                    └──────────────┘
```                    

Three of those services connect to [vault](https://www.vaultproject.io/) to retrieve database credentials. The frontend container serves a static file.


# Form3 Platform Exercise — Improved Implementation

## What Changed (vs Original)

**Old setup**

* Monolithic `main.tf`, hard-coded values.
* Secrets/policies duplicated per service & env.
* No **staging** environment.
* Race conditions: containers could start before Vault was seeded.
* Vault health checks flapped to “unhealthy”.
* `run.sh` didn’t enable auth idempotently.

**New setup**

* **Modular Terraform**

  * `modules/service` → creates secret, policy, user for `(service, env)`
  * `modules/container` → starts Docker container
  * `main.tf` loops over `services × environments`
* **Environment segregation**
  Development, Production, **Staging**
  Separate Docker networks (`*_development`, `*_production`, `*_staging`)
* **Dependency wiring**
  Containers wait until Vault is seeded (`dependency_token`)
* **Secrets de-duplication**
  All tokens, passwords, addresses in `terraform.tfvars`
* **Operational fixes**

  * `run.sh` waits for `/sys/health`, enables `userpass` idempotently
  * Tolerant Docker healthchecks
  * Early fail if `.env.vault` missing
* **Security hardening**

  * Tokens in `.env.vault` (gitignored in real life)
  * Sensitive Terraform vars
  * Removed blanket `ignore_changes`

---

## Repo Structur

```
.
├── .env.vault               # tokens for demo (gitignore in real use)
├── docker-compose.yml
├── run.sh                   # start, wait, enable auth, terraform apply
└── tf/
    ├── main.tf              # top-level loops, providers
    ├── locals.tf            # vault_providers map
    ├── variables.tf         # inputs
    ├── terraform.tfvars     # demo values
    └── modules/
        ├── service/         # secret, policy, user
        └── container/       # docker container
```

---

## Running

1. **Create `.env.vault`** at repo root:

```bash
VAULT_DEV_TOKEN=xxxx
VAULT_PROD_TOKEN=yyyy
VAULT_STAGING_TOKEN=zzzz
```

2. **Bring up environment**

```bash
vagrant up
```

Provisioner will:

* Build service images
* Start 3 Vaults (dev, prod, staging)
* Wait for `/v1/sys/health`
* Enable `userpass` auth
* Run `terraform apply` to seed secrets & start containers

3. **Verify**

Inside VM:

```bash
docker ps
```

All containers should be running. Logs should show `service started` + secret.

Teardown:

```bash
vagrant destroy -f
```

---

## CI/CD Fit

This design maps cleanly to a pipeline:

1. **Lint & validate**

   * `terraform fmt -check`
   * `terraform validate`
   * `tflint` (optional)

2. **Plan**

   ```bash
   terraform plan -out planfile
   ```

3. **Review**

   * Store plan in artifact
   * Optionally require PR approval

4. **Apply**

   ```bash
   terraform apply planfile
   ```

5. **Environment segregation**

   * Each env (`development`, `staging`, `production`) can be wired to its own state backend in a pipeline matrix.
   * Secrets/tokens come from CI secret store (Vault, GitHub Actions Secrets, etc.), not `.env.vault`.

6. **Extensibility**

   * To add a new service: update `locals.services` list, pipeline automatically provisions secret + container for each env.
   * To add a new env: add entry in `locals.vault_providers`, loop covers the rest.

---

## Why the Original Failed (and Fixes)

* **404 on `auth/userpass`** → fixed by enabling auth in `run.sh` before Terraform.
* **Race between Vault & containers** → fixed with `dependency_token` wiring.
* **Unhealthy Vault healthchecks** → tolerant CMD-SHELL healthcheck.
* **Hard-coded duplication** → DRY via loops + modules.
* **No staging** → staging added with no duplication.

---

## Security Notes

* `.env.vault` used here only for demo → in real CI, use Vault/AppRole or OIDC.
* Mark secrets `sensitive = true`.
* Don’t commit tokens or `terraform.tfvars` with passwords.
* Use Vault Agent/sidecar injection in real workloads instead of env vars.

---

## Compliance with Brief

* Pure Terraform (no Terragrunt/tfenv).
* Only modified `tf/**`, `run.sh`, `docker-compose.yml`.
* Development + Production kept as-is, **Staging added**.
* All envs come up with `vagrant up`.
* Containers print `service started` and read secrets.
