## NorthStar Airlines landing zone governance

Terraform and GitHub Actions to govern an AWS organization with hundreds of
accounts. Controls are attached to organizational units (OUs), so an account
gets its guardrails and access from where it sits and nothing is configured
per account.

### Key features

+ **OU tree from a list**: The whole structure is a list of paths such as `Workloads/Prod`.
+ **Account vending**: A new account is one line with its name, OU and owner.
+ **Access by group and OU**: IAM Identity Center permission sets are assigned to groups synced from Entra ID with SCIM.
+ **Guardrails as files**: One service control policy (SCP) per JSON file, attached to OUs and tried on a staging OU first.
+ **Drift detection**: A daily plan of every layer opens an issue when AWS no longer matches `main`.
+ **Keyless pipeline**: GitHub Actions plans on pull requests and applies on merge, using OIDC and no stored keys.

### Repository layout

Layers are applied in this order, each with its own state.

| Folder | What it manages |
| --- | --- |
| `01-organization` | OU tree |
| `02-bootstrap` | Deployment account, state bucket, GitHub OIDC and pipeline roles. Run once by hand |
| `03-accounts` | Accounts |
| `04-identity` | Permission sets and group assignments per OU |
| `05-guardrails` | SCPs in `scps/` and their attachments |
| `modules` | `ou-tree`, `account-vending`, `identity-access` |

Layers find OUs by their `OUPath` tag, so no remote state is shared between
them.

### Status

| Capability | Status |
| --- | --- |
| OU tree, bootstrap, account vending | Applied in a test organization |
| Identity Center with Entra ID and SCIM | Applied |
| SCPs | Applied |
| Checks, plan on pull request, apply on merge | Running |
| Daily drift detection | Running |
| Baseline inside every account, shared services | Designed, not built |
| Exceptions with an expiry date | Designed, not built |

The test organization has a low account quota, so only part of the account
list exists there. Its GitHub plan has no required reviewers on environments,
so the approval is the pull request review.

## Getting started

You need Terraform 1.10 or later and credentials for the management account.
On a new organization, follow [02-bootstrap/README.md](02-bootstrap/README.md)
first.

First, enable SCPs on the organization root. This is done once:

```bash
aws organizations enable-policy-type --root-id <r-xxxx> --policy-type SERVICE_CONTROL_POLICY
```

Then, copy the backend settings into the layer and set the state bucket:

```bash
cp backend.example.hcl 01-organization/backend.local.hcl
```

Finally, initialize and plan the layer:

```bash
cd 01-organization
terraform init -backend-config=backend.local.hcl
terraform plan -var-file=northstar.tfvars
```

The other layers work the same way, in the order of their numbers.

## Common changes

Every change is a pull request against the `northstar.tfvars` of a layer.

To add an account, add one line to `03-accounts/northstar.tfvars`:

```hcl
checkin-dev = { ou = "Workloads/Dev", owner = "checkin" }
```

The account is created in the OU, inherits the SCPs above it, and gets the
group assignments of that OU on the next identity apply.

To add or change a guardrail, put the JSON file in `05-guardrails/scps/`,
attach it to `PolicyStaging` first, then promote it OU by OU.

To retire an account, move it to `Suspended`, which denies everything.
Closing it is a manual step: the pipeline role is denied `CloseAccount`.

## Pipeline

| Workflow | When | What |
| --- | --- | --- |
| `terraform` | Pull request | fmt, validate, tflint, module tests |
| `trivy`, `checkov` | Pull request | Security scans |
| `deploy` | Pull request | Plan of each layer with a read-only role, shown in the job summary |
| `deploy` | Merge to main, or manual run | Apply of each layer in order, from the `production` environment |
| `drift` | Daily, or manual run | Plan of each layer, opens an issue if AWS differs from `main` |

GitHub authenticates with OIDC to the deployment account, and from there
assumes a governance role in the management account. The repository needs two
variables, `DEPLOYMENT_ACCOUNT_ID` and `MANAGEMENT_ACCOUNT_ID`.

## Drift

A change made by hand in AWS, such as an SCP detached in the console, is not
in git and no pull request shows it. The `drift` workflow plans every layer
each morning with the read-only role. If a plan is not empty, the job fails
and opens an issue named after the layer, for example `Drift in 05-guardrails`,
labelled `infra` and `drift`, with a link to the run that shows the plan.

There are two ways to close the issue:

+ **The change was wrong**: Run the `deploy` workflow by hand. It applies `main` again and puts the resource back.
+ **The change should stay**: Open a pull request that brings the code in line with it.

The same check catches a failed deployment: a layer that did not apply stays
different from `main` until it is fixed.

## Testing

Module tests use a mocked provider and need no credentials:

```bash
cd modules/account-vending
terraform init -backend=false
terraform test
```

To add the pre-commit hooks (gitleaks, fmt, tflint), run `lefthook install`.

## Security

No account IDs, keys or state are stored in this repository. Backend settings
and bootstrap values live in local files that git ignores.
