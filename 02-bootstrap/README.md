# Bootstrap

The pipeline cannot create the account that holds its own identity and state,
so these two steps run once, by an administrator, from a laptop.

| Step | Creates | Runs against |
| --- | --- | --- |
| `01-account` | The deployment account, inside the `Infrastructure` OU | Management account |
| `02-foundation` | State bucket and KMS key, GitHub OIDC provider, pipeline roles (deployment account); governance roles (management account) | Both |

## Order

1. Apply `01-organization/` so the `Infrastructure` OU exists.
2. `01-account`:
   ```
   terraform init
   terraform plan  -var-file=<org>.tfvars -out=tfplan
   terraform apply tfplan
   ```
   Note the `deployment_account_id` output. New accounts can take a few
   minutes before their `OrganizationAccountAccessRole` can be assumed.
3. `02-foundation`: put the account ID in its tfvars, then plan and apply the
   same way.
4. In GitHub, create the environment named by `github_apply_environment` and
   add required reviewers. Only jobs in that environment can assume the apply
   role.
5. Move the state to the bucket: copy `backend.example.hcl` to
   `backend.local.hcl` in each layer, then
   `terraform init -migrate-state -backend-config=backend.local.hcl`.

From then on every change goes through pull requests.

## What the pipeline can and cannot do

- Plan role: any pull request, read state, write lock files, assume the
  read-only governance role.
- Apply role: only jobs in the protected environment, read and write state,
  assume governance roles.
- Neither can close accounts, remove them from the organization, or turn off
  trusted access. Those are explicit human steps.
