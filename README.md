# NorthStar Airlines landing zone governance

Terraform and GitHub Actions that govern an AWS organization with hundreds of
accounts. Controls are attached to organizational units (OUs), so an account
gets its guardrails, access and baseline from where it sits. Nothing is
configured per account.

## Layout

Layers are applied in this order, each with its own state.

| Folder | What it manages |
| --- | --- |
| `01-organization` | OU tree, from a list of paths |
| `02-bootstrap` | Core accounts, state bucket, organization trail, pipeline roles. Applied once by hand, see its [README](02-bootstrap/README.md) |
| `03-baseline` | What every account starts with, as a CloudFormation StackSet: AWS Config and three rules, alerts to the log archive account, Access Analyzer, a permissions boundary |
| `04-accounts` | Accounts, one line each |
| `05-identity` | Permission sets and Entra ID group assignments per OU |
| `06-guardrails` | One SCP per JSON file, attachments per OU, exceptions with an expiry date |
| `modules` | `ou-tree`, `account-vending`, `identity-access` |

## Decisions

+ **Controls on OUs, accounts as data.** A new account is one line. It inherits SCPs, gets the baseline when it joins the OU, and gets the group access of that OU.
+ **Plain Terraform, not Control Tower.** One repository and one pipeline. The baseline is the exception: a StackSet reaches a new account with no pipeline run and no admin role in it.
+ **Keyless pipeline with two roles.** GitHub signs in with OIDC. Pull requests plan with a read-only role, merges apply from one environment.
+ **Prevent, then detect.** SCPs block. AWS Config rules flag what cannot be blocked, such as a resource without its `Owner` and `Environment` tags, and every non-compliant result is sent to one topic in the log archive account.
+ **Drift includes what was created by hand.** A daily plan of every layer opens an issue when AWS drifts from `main`, and also when an SCP, an OU or an account exists that is not in this repository.
+ **New guardrails start on a canary.** They are attached to `PolicyStaging` first, then promoted OU by OU.
+ **Exceptions expire.** An account can be exempt from one SCP for at most 90 days, in `06-guardrails/exceptions.tf`.
+ **The pipeline cannot touch its own audit trail.** The trail is created in the bootstrap and the pipeline roles have no CloudTrail write access.

## Run it

Terraform 1.10 or later and credentials for the management account. On a new
organization, follow the bootstrap README first.

```bash
cp backend.example.hcl 01-organization/backend.local.hcl   # set the state bucket
cd 01-organization
terraform init -backend-config=backend.local.hcl
terraform plan -var-file=northstar.tfvars
```

The other layers work the same way, in the order of their numbers.

## Pipeline

| Workflow | When | What |
| --- | --- | --- |
| `terraform`, `trivy`, `checkov` | Pull request | fmt, validate, tflint, cfn-lint, tests, security scans |
| `deploy` | Pull request | Plan of the layers the change touches |
| `deploy` | Merge to main | Apply of those layers, in order |
| `drift` | Daily | Plan of every layer and of the bootstrap, opens an issue labelled `infra` and `drift` |

Repository variables: `DEPLOYMENT_ACCOUNT_ID`, `MANAGEMENT_ACCOUNT_ID`,
`OIDC_REPOSITORY` and `ROOT_EMAIL_TEMPLATE` (for example `aws+%s@example.com`).

## Common changes

| To | Change |
| --- | --- |
| Add an account | One line in `04-accounts/northstar.tfvars` |
| Change every account | `03-baseline/baseline.yaml`, rolled out a quarter of the accounts at a time |
| Add a guardrail | A JSON file in `06-guardrails/scps/`, attached to `PolicyStaging` first |
| Grant an exception | An entry in `06-guardrails/exceptions.tf` with a reason and a date |
| Retire an account | Move it to `Suspended`. Closing it stays a manual step |

## Status

Applied in a test organization with Entra ID. Its account quota is low, so
part of the account list is commented out. Its GitHub plan has no required
reviewers or branch protection, so the approval is the pull request review.
The shared network and the security tooling account are designed, not built.
Until then the log archive account receives the alerts. Set `alert_email` in
`03-baseline` to subscribe to them, and `config_aggregator = true` for one
view of the results across accounts, after Config is delegated to that
account (see the bootstrap README).

No account IDs, emails, keys or state are stored in this repository.
