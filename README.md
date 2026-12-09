# NorthStar Airlines landing zone governance

Terraform and GitHub Actions to govern an AWS organization with hundreds of
accounts. Controls are attached to organizational units (OUs), so an account
gets its guardrails and access from where it sits and nothing is configured
per account.

### Key features

+ **OU tree from a list**: The whole structure is a list of paths such as `Workloads/Prod`.
+ **Account vending**: A new account is one line with its name, OU and owner.
+ **Access by group and OU**: IAM Identity Center permission sets are assigned to groups synced from Entra ID with SCIM.
+ **Guardrails as files**: One service control policy (SCP) per JSON file, attached to OUs and tried on a staging OU first.
+ **Account baseline**: Every account gets the same starting settings from a CloudFormation StackSet, as soon as it joins an OU.
+ **Organization trail**: One CloudTrail trail records every account and region into the `log-archive` account.
+ **Violations detected**: AWS Config rules in every account flag what the SCPs do not prevent, such as SSH open to the internet.
+ **Permissions boundary**: Teams can administer their accounts, and an SCP refuses any role created without the boundary the baseline provides.
+ **Exceptions that expire**: An account can be exempt from one SCP until a date, with the reason kept in git.
+ **Drift detection**: A daily plan of every layer, and of the bootstrap, opens an issue when AWS no longer matches `main`.
+ **Keyless pipeline**: GitHub Actions plans on pull requests and applies on merge, using OIDC and no stored keys.

### Repository layout

Layers are applied in this order, each with its own state.

| Folder | What it manages |
| --- | --- |
| `01-organization` | OU tree |
| `02-bootstrap` | Deployment and security accounts, state bucket, organization trail, GitHub OIDC and pipeline roles. Run once by hand |
| `03-baseline` | StackSets with the settings every account starts with, in `baseline.yaml`, and the AWS Config bucket. Run from the deployment account |
| `04-accounts` | All other accounts |
| `05-identity` | Permission sets and group assignments per OU |
| `06-guardrails` | SCPs in `scps/` and their attachments |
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
| Account baseline with AWS Config and its rules | Applied |
| Organization trail | Applied |
| Shared network and security tooling accounts | Designed, not built |
| Exceptions with an expiry date | Running |
| Permissions boundary for team roles | Built, on `PolicyStaging` first |

The test organization has a low account quota, so only part of the account
list exists there. Its GitHub plan has no required reviewers on environments,
so the approval is the pull request review.

## Getting started

You need Terraform 1.10 or later and credentials for the management account.
On a new organization, follow [02-bootstrap/README.md](02-bootstrap/README.md)
first.

First, enable SCPs on the organization root, let StackSets deploy across the
organization and let CloudTrail read it. This is done once, in the management
account:

```bash
aws organizations enable-policy-type --root-id <r-xxxx> --policy-type SERVICE_CONTROL_POLICY
aws cloudformation activate-organizations-access
aws organizations enable-aws-service-access --service-principal cloudtrail.amazonaws.com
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

To add an account, add one line to `04-accounts/northstar.tfvars`:

```hcl
checkin-dev = { ou = "Workloads/Dev", owner = "checkin" }
```

The account is created in the OU, inherits the SCPs above it, receives the
baseline stack, and gets the group assignments of that OU on the next identity
apply.

To change what every account starts with, edit `03-baseline/baseline.yaml`.
The StackSet rolls the change out to all accounts, a quarter at a time, and
stops if more than 5% fail. Today the baseline blocks public sharing of EBS
snapshots, turns on IAM Access Analyzer, records every resource with AWS
Config into a bucket in the `log-archive` account, adds a read-only role for
the pipeline, and adds the `northstar-team-boundary` policy.

It also adds three AWS Config rules. SCPs prevent, these detect: a missing
`Owner` tag on instances, volumes and databases, a bucket that does not block
public access, and a security group with SSH open to the internet. The result
is in AWS Config of each account:

```bash
aws configservice describe-compliance-by-config-rule --config-rule-names northstar-no-open-ssh
```

A view across all accounts needs an aggregator in the `security-tooling`
account, which is not built.

Teams can be administrators of their own accounts. The boundary is the ceiling
for the roles they create: a role with it cannot change the platform's roles or
the boundary, and cannot create a role without it. The
`require-permissions-boundary` SCP refuses any new role that does not carry
it, and `protect-platform-roles` stops anyone in the account, administrators
included, from changing the `northstar-*` roles the platform placed there.
Both are attached to `PolicyStaging` only, until they are promoted.

To add or change a guardrail, put the JSON file in `06-guardrails/scps/`,
attach it to `PolicyStaging` first, then promote it OU by OU.

To exempt an account from a guardrail for a while, add an entry to
`06-guardrails/exceptions.tf`:

```hcl
{
  account = "booking-dev"
  scp     = "restrict-regions"
  reason  = "Failover test of the booking API in us-east-1"
  expires = "2027-01-15"
}
```

The pull request review is the approval and git keeps the record. The date
can be at most 90 days away. After it, the exemption drops out of the plan:
the daily drift check opens an issue and the next apply removes it from the
SCP. Nobody has to remember to clean up.

To retire an account, move it to `Suspended`, which denies everything. It
keeps its baseline stack, so it is still recorded.
Closing it is a manual step: the pipeline role is denied `CloseAccount`.

## Pipeline

| Workflow | When | What |
| --- | --- | --- |
| `terraform` | Pull request | fmt, validate, tflint, cfn-lint on the baseline templates, tests |
| `trivy`, `checkov` | Pull request | Security scans |
| `deploy` | Pull request | Plan of the layers the change touches and the ones that depend on them, with a read-only role, shown in the job summary |
| `deploy` | Merge to main | Apply of those layers in order, from the `production` environment. A manual run applies all of them |
| `drift` | Daily, or manual run | Plan of each layer and of the bootstrap foundation, opens an issue if AWS differs from `main` |

GitHub authenticates with OIDC to the deployment account, and from there
assumes a governance role in the management account. The repository needs
four variables: `DEPLOYMENT_ACCOUNT_ID`, `MANAGEMENT_ACCOUNT_ID`,
`OIDC_REPOSITORY` with the `github_repository` value given to the bootstrap,
and `ROOT_EMAIL_TEMPLATE` with the root email of new accounts, such as
`aws+%s@example.com`. For a local run of `04-accounts`, put `email_template`
in a `local.auto.tfvars` file, which git ignores.

## Drift

A change made by hand in AWS, such as an SCP detached in the console, is not
in git and no pull request shows it. The `drift` workflow plans every layer
each morning with the read-only role. If a plan is not empty, the job fails
and opens an issue named after the layer, for example `Drift in 06-guardrails`,
labelled `infra` and `drift`, with a link to the run that shows the plan.

There are two ways to close the issue:

+ **The change was wrong**: Run the `deploy` workflow by hand. It applies `main` again and puts the resource back.
+ **The change should stay**: Open a pull request that brings the code in line with it.

The same check catches a failed deployment: a layer that did not apply stays
different from `main` until it is fixed.

The bootstrap foundation is checked the same way, although the pipeline never
applies it: the state bucket, the pipeline roles and the organization trail
are the things most worth knowing about if they change. That issue is closed
by applying the bootstrap again by hand.

## Testing

The `account-vending` and `identity-access` modules have tests, and so does
the exception logic in `06-guardrails`: an active exception exempts the
account, an expired one is dropped, one longer than 90 days is refused. They
use a mocked provider and need no credentials:

```bash
cd modules/account-vending
terraform init -backend=false
terraform test
```

To add the pre-commit hooks (gitleaks, fmt, tflint), run `lefthook install`.

## Security

No account IDs, keys or state are stored in this repository. Backend settings
and bootstrap values live in local files that git ignores.
