# aws-enterprise-security-architecture
A hub-and-spoke AWS network with hybrid on-premises connectivity over a site-to-site IPsec VPN, event-driven security automation, and immutable audit storage. Provisioned end to end with Terraform.

# Enterprise Secure Architecture (ESA)

A hub-and-spoke AWS network with hybrid on-premises connectivity over a site-to-site
IPsec VPN, event-driven security automation, and immutable audit storage. Provisioned
end to end with Terraform.

This repository is both a working deployment and a build log. The architecture matters,
but the **decisions and the debugging** matter more, so they're documented honestly below —
including the things that broke and why.

![Architecture diagram](architecture.svg)

---

## What this project demonstrates

- **Multi-VPC hub-and-spoke routing** through an AWS Transit Gateway, with intentional,
  inspectable routing between network segments rather than a flat mesh.
- **Hybrid connectivity** to a *simulated* on-premises environment via a site-to-site
  IPsec VPN, terminated on a self-managed Linux VPN appliance (IKEv2, AES-256, NAT-T).
- **Event-driven security automation** — a Lambda function that auto-remediates
  overly-permissive security group rules in near real time.
- **Immutable audit storage** — an S3 bucket with Object Lock in compliance mode.
- **Infrastructure as Code throughout** — modular Terraform, re-deployable from zero,
  and portable enough to have survived a full AWS region migration.

---

## Architecture overview

| Layer | What it does |
|-------|--------------|
| **Networking** | Hub VPC (`10.0.0.0/16`) + two spoke VPCs (`10.1.0.0/16`, `10.2.0.0/16`), each attached to a central Transit Gateway. Spokes route outbound through the TGW; the hub holds routes to both spokes and to on-prem. |
| **Hybrid connectivity** | Simulated on-prem VPC (`192.168.0.0/16`) connected to the TGW over a site-to-site IPsec VPN. A Customer Gateway represents the on-prem edge; a Linux VPN appliance terminates the tunnel. |
| **Security automation** | CloudTrail → EventBridge rule → Lambda. The function inspects `AuthorizeSecurityGroupIngress` events and revokes any rule exposing SSH (port 22) to `0.0.0.0/0` or `::/0`. |
| **Immutable storage** | S3 bucket with versioning + Object Lock (COMPLIANCE mode) as a tamper-resistant audit vault. |

### Tech stack
`Terraform` · `AWS Transit Gateway` · `Site-to-Site VPN` · `EC2 (Amazon Linux 2023)` ·
`Libreswan` · `Lambda (Python)` · `EventBridge` · `CloudTrail` · `S3 Object Lock` · `IAM`

---

## Repository structure

```
.
├── main.tf                 # root module — wires the modules together
├── variables.tf
├── terraform.tfvars        # environment values (subnets, CIDRs, region)
├── encryption_checker.py   # 
├── modules/
│   ├── networking/         # VPCs, subnets, Transit Gateway, attachments, routing
│   ├── hybrid_connectivity/# on-prem VPC, VPN, customer gateway, Libreswan appliance
│   ├── security_automation/# EventBridge rule, Lambda remediation bot, permissions
│   ├── identity_ad/         # IAM roles/policies for the automation
│   └── immutable_storage/  # S3 Object Lock audit vault
└── src/
    └── app.py              # Lambda remediation handler
```

---

## How the VPN appliance works

The simulated on-prem side runs an EC2 instance acting as a VPN gateway. Because a real
on-prem router sends traffic *into a tunnel* (not at a Transit Gateway), the appliance is
configured to behave like one:

- **IP forwarding enabled** (`net.ipv4.ip_forward = 1`) — the box routes, it isn't just a host.
- **Source/destination check disabled** on the ENI — AWS won't drop packets whose
  source/dest isn't the instance's own IP.
- **Libreswan** terminates the IKEv2 tunnel. Configuration is rendered at boot via Terraform's
  `templatefile()` using the tunnel address and pre-shared key that AWS generates with the
  VPN connection.
- The on-prem route table sends AWS-bound traffic (`10.0.0.0/8`) to the appliance's ENI;
  the appliance encrypts it into the tunnel; the TGW carries it to the spokes — and a static
  TGW route carries the replies back.

**Verified path:** a ping from the on-prem appliance to a spoke A instance round-trips
encrypted, through the Transit Gateway, in **~2 ms** with 0% loss.

---

## Build log: things that broke, and what they taught me

This section is deliberate. Anyone can post a clean diagram; the value is in the failure modes.

**`InvalidTransitGatewayID.NotFound` on a Transit Gateway that existed.**
A VPC route table can only target a TGW if its VPC is *attached* to that TGW. When it isn't,
AWS returns a misleading "not found" instead of "not attached." The fix was understanding the
attachment model, not the error text.

**`InvalidTransitGatewayAttachmentID.Malformed`.**
AWS resource IDs are self-describing by prefix. I'd passed a `vpn-…` (connection) ID where a
`tgw-attach-…` (attachment) ID was required. "Malformed" meant *wrong ID type*, not corrupt data.

**`No match for argument: strongswan`.**
Amazon Linux 2023 doesn't ship strongSwan in its default repos, and EPEL's RHEL-9 packages don't
map cleanly to AL2023. Switched to **Libreswan**, the platform-native IPsec implementation AWS
recommends — fewer moving parts, no external repo. The IPsec *concepts* transferred directly;
only the config syntax changed.

**Tunnel UP, but zero traffic.**
`ipsec trafficstatus` showed `outBytes` climbing while `inBytes` stayed at 0 — packets leaving,
nothing returning. That signature pointed past the crypto entirely: the far-end security group
was silently dropping ICMP. Adding an inbound rule for the on-prem CIDR fixed it instantly.

**The bot defended the infrastructure against me.**
While testing, an SSH-from-anywhere rule I added for access was revoked by my own remediation
Lambda within seconds. Working as designed — and a good reminder to scope management access to a
specific IP.

**A full region migration.**
Moved the entire stack between regions by changing variables — which surfaced every place a value
was implicit rather than explicit (provider region, availability zones, hardcoded assumptions).
A good stress test of how portable the IaC really was.

---

## Deploying it yourself

> **Cost note:** Transit Gateway attachments, the VPN connection, and the EC2 appliance bill
> hourly. Run `terraform destroy` when you're not actively testing.

```bash
# 1. Configure your values
cp terraform.tfvars.example terraform.tfvars   # then edit region, CIDRs, subnets

# 2. Initialize and review
terraform init
terraform plan

# 3. Deploy
terraform apply

# 4. Tear down when done
terraform destroy
```

**Prerequisites:** Terraform ≥ 1.x, an AWS account with appropriate permissions, and
sufficient VPC quota in your target region (this stack creates four VPCs).

> **Security:** `terraform.tfstate` contains VPN pre-shared keys in plaintext. State files,
> `.terraform/`, and any `*.tfvars` with secrets are git-ignored. Never commit them.

---

## Roadmap

Deliberate next steps, listed because knowing what you *didn't* build is part of the design:

- [ ] **Second VPN tunnel** for high availability (AWS provides two per connection; this build uses one).
- [ ] **BGP dynamic routing** over the tunnels instead of static routes (FRR on the appliance).
- [ ] **TGW segmentation** via custom route tables — prevent spoke-to-spoke traffic, hub-and-on-prem only.
- [ ] **SSM Session Manager** for appliance access, removing all inbound SSH entirely.
- [ ] **Remote state backend** (S3 + DynamoDB lock) instead of local state.
- [ ] **CI/CD pipeline** for `plan`/`apply` with policy checks.

---

## A note on this README

The build log above is intentionally honest about what broke. In production work, the
difference between a working system and a broken one is rarely knowing the syntax — it's
the discipline of reading errors as evidence and chasing them all the way down. That's the
skill this project actually represents.
