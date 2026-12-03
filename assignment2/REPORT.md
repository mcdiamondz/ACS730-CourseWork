# ACS730 Assignment 2 Report

## Introduction
This assignment implements a configuration management pipeline using Ansible and Packer to deploy a web server on AWS EC2. Two approaches are compared: (1) Terraform + Ansible for post-provisioning configuration, and (2) a pre-baked Golden AMI built with Packer. The assignment demonstrates dynamic inventory, idempotent Ansible roles, GitHub Actions pipeline integration, and boot-time performance comparison.

---

## Dynamic Inventory

**Implementation**: The dynamic inventory uses the amazon.aws.aws_ec2 plugin (assignment2/ansible/inventory/aws_ec2.yml) targeting instances by tag Lab=assignment1 with state running.

**Key features**:
- Hostnames use instance-id for unique identification
- Groups created from tags.Environment (prefix env_) and tags.Name (prefix name_)
- SSM connection configured via compose variables with S3 bucket for file transfer
- No manually maintained host list -- fully dynamic based on AWS tags

**Evidence**: evidence/inventory-graph.txt shows the inventory structure with groups env_dev, env_tf_ansible_test, and name_acs730_a2_tf_ansible_test.

---

## Ansible Role Structure

**Location**: assignment2/ansible/roles/webserver/

**Structure** (via ansible-galaxy init):
`
webserver/
├── defaults/main.yml       # Configurable variables
├── handlers/main.yml       # Reload nginx on template change
├── meta/main.yml           # Role metadata
├── tasks/main.yml          # Main task list
├── templates/index.html.j2 # Jinja2 template
├── tests/                  # Test playbook
└── vars/main.yml           # Role variables
`

**Idempotency design**:
- Uses dnf module with state: present -- no change if package installed
- Uses systemd module with enabled: true, state: started -- no change if already running
- Uses template module -- only changes if template content differs
- Uses uri module with retries for verification

**Jinja2 template** (index.html.j2): Renders dynamic content including instance ID ({{ ec2_instance_id }}) and Ansible version ({{ ansible_version.full }}).

---

## Idempotency Proof

Two consecutive runs against the same host (i-0eb69f8cbcc901081):

**Run 1** (evidence/idempotency-run1.txt): changed=2 (package install + template deploy)
**Run 2** (evidence/idempotency-run2.txt): changed=0 -- zero changes on second run

The role is fully idempotent: subsequent runs produce no changes when the system is already in the desired state.

---

## Pipeline Integration (GitHub Actions)

**Workflow**: .github/workflows/assignment2-deploy.yml

**Connection Method Chosen**: **Option A -- Ansible over SSM using community.aws.aws_ssm**

**Justification**:
1. **No inbound SSH required** -- eliminates port 22 exposure to 0.0.0.0/0
2. **Leverages existing AWS credentials** -- uses the same session-scoped OIDC credentials from aws-actions/configure-aws-credentials
3. **S3 bucket for file transfer** -- reuses the Week 3 state bucket (acs730-lab6-ssm-305951028316)
4. **Managed by AWS** -- no long-lived SSH keys to rotate or store as GitHub secrets
5. **Audit trail** -- all SSM sessions logged to CloudWatch

This is the more secure approach for production workloads. Option B (ephemeral key pairs) adds complexity without improving security posture.

---

## Golden AMI with Packer

**Template**: assignment2/packer/golden-ami.pkr.hcl

**Configuration**:
- Source AMI: Latest AL2023 (al2023-ami-2023.*-kernel-6.1-x86_64)
- Instance type: t3.micro
- IAM instance profile: LabInstanceProfile
- Provisioner: Shell script installs nginx, enables service, deploys static HTML
- Post-processor: Manifest output for AMI ID tracking

**Built AMI**: ami-0f4d4a5b1bc0144c0 (acs730-a2-amibifa-golden-20261203-100031)

**Evidence**: evidence/golden-ami.png (Packer build output showing successful AMI creation)

---

## Boot-Time Comparison

### Test Methodology
1. **Golden AMI path**: Launch instance from pre-baked AMI -- measure time to HTTP 200
2. **Terraform+Ansible path**: Launch from base AL2023 AMI -- wait for SSM -- run Ansible playbook -- measure time to HTTP 200

### Results

| Metric | Golden AMI | Terraform + Ansible |
|--------|------------|---------------------|
| Launch to HTTP 200 | **211 seconds** | **275 seconds** |
| Difference | **64 seconds faster** | -- |

**Golden AMI instance**: i-07274e05a980e7129 (IP: 98.82.31.164)
**Terraform+Ansible instance**: i-07258516b29db79be (IP: 32.192.6.126)

**Analysis**: The Golden AMI is ~23% faster because nginx is pre-installed and configured. The Terraform+Ansible path adds SSM agent startup time (~60s), Ansible fact gathering, package installation, and template deployment overhead.

---

## Comparison: High-Frequency vs Low-Frequency Deployment Teams

### Team Deploying Dozens of Times Per Day (High Frequency)

**Recommendation**: **Golden AMI (Packer) approach**

**Rationale**:
1. **Speed**: 64s faster per launch compounds significantly at scale -- saves ~1,920 minutes/month at 30 deployments/day
2. **Consistency**: Immutable infrastructure eliminates configuration drift; every instance is identical
3. **Rollback**: Instant rollback by launching previous AMI -- no re-provisioning needed
4. **Pipeline efficiency**: CI builds AMI once; deployments become simple run-instances calls
5. **Reduced failure surface**: No runtime configuration step means fewer moving parts during deployment

**Trade-offs accepted**: Longer feedback loop for AMI changes (rebuild required), but this is offset by automated Packer builds in CI.

### Team Deploying Once Per Month (Low Frequency)

**Recommendation**: **Terraform + Ansible approach**

**Rationale**:
1. **Agility**: Configuration changes apply immediately without AMI rebuild cycle
2. **Operational simplicity**: No AMI lifecycle management (deregister, snapshot cleanup, version tracking)
3. **Cost efficiency**: No storage costs for multiple AMI versions and snapshots
4. **Auditability**: Ansible playbook serves as living documentation of server state
5. **Flexibility**: Easy to test configuration changes against running instances before committing

**Trade-offs accepted**: Slower launches (acceptable at monthly cadence), potential for drift if manual changes occur (mitigated by idempotent re-runs).

---

## Conclusion

Both approaches are valid; the choice depends on deployment velocity and organizational constraints. The Golden AMI excels in high-throughput environments where launch latency and consistency are paramount. Terraform+Ansible suits lower-frequency deployments where agility and operational simplicity outweigh raw speed.

**Key takeaway**: This assignment demonstrates that infrastructure-as-code is not one-size-fits-all. Measuring actual boot times in your environment (as done here: 211s vs 275s) provides concrete data for architectural decisions rather than relying on theoretical trade-offs.

---

## Cleanup Completed

All test instances terminated:
- Golden AMI test: i-07274e05a980e7129 ✓
- Terraform+Ansible test: i-07258516b29db79be ✓

Golden AMI and snapshot remain for grading verification; can be removed via the workflow's cleanup job.
