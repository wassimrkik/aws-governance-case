# Bootstrap

The pipeline cannot create the account that holds its own identity and state,
so these two steps run once, by an administrator, from a laptop. The
security accounts are created here too, because the baseline needs
`log-archive` before any other account is vended.

| Step | Creates | Runs against |
| --- | --- | --- |
| `01-account` | The deployment account in the `Infrastructure` OU, and `log-archive` and `security-tooling` in the `Security` OU | Management account |
| `02-foundation` | State bucket and KMS key, GitHub OIDC provider, pipeline roles (deployment account); governance roles and the organization trail (management account); the trail bucket (`log-archive`) | All three |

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
3. Let StackSets and CloudTrail work across the organization, from the
   management account. `02-foundation` makes the deployment account the
   StackSets delegated administrator, creates the organization trail, and
   fails without these:
   ```
   aws cloudformation activate-organizations-access
   aws organizations enable-aws-service-access --service-principal cloudtrail.amazonaws.com
   ```
4. `02-foundation`: put the account ID in its tfvars, then plan and apply the
   same way.
5. In GitHub, create the environment named by `github_apply_environment`, with
   required reviewers if the plan allows it. Only jobs in that environment can
   assume the apply role.
6. Move the state to the bucket: copy `backend.example.hcl` to
   `backend.local.hcl` in each layer, then
   `terraform init -migrate-state -backend-config=backend.local.hcl`.

7. Optional, for one view of the AWS Config results across accounts: delegate
   Config to the log archive account, then set `config_aggregator = true` in
   `03-baseline`.
   ```
   aws organizations enable-aws-service-access --service-principal config.amazonaws.com
   aws organizations register-delegated-administrator \
     --account-id <log-archive id> --service-principal config.amazonaws.com
   ```

From then on every change goes through pull requests.

## What the pipeline can and cannot do

- Plan role: any pull request, read state, write lock files, assume the
  read-only governance role.
- Apply role: only jobs in the protected environment, read and write state,
  assume governance roles.
- Neither can close accounts, remove them from the organization, or turn off
  trusted access. Those are explicit human steps.
- Neither can change CloudTrail. The trail that records what the pipeline
  does is created here, by an administrator.

## Drift

`02-foundation` is not applied by the pipeline, but the daily drift check plans
it with read-only roles: the governance role in the management account and the
role the baseline places in the deployment and `log-archive` accounts. Its
values come from repository variables. A drift issue on it is fixed by applying
this step again by hand. `01-account` is not checked.
