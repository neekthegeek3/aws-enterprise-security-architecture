#!/bin/bash
set -euo pipefail

# 1. Install Libreswan (native AL2023 package)
dnf install -y libreswan

# 2. enable IPv4 forwarding via sysctl (persistent, not just runtime)
echo "net.ipv4.ip_forward = 1" > /etc/sysctl.d/99-ipsec.conf
sysctl --system

# 3. Initialize NSS Database (Libreswan requirement, first boot)
ipsec initnss

# 4. Create Secret file (FIXED: Use /etc/ipsec.d/ or /etc/ipsec.secrets)
cat << 'EOF' > /etc/ipsec.d/aws.secrets
${eip_public_ip} ${tunnel1_addr} : PSK "${tunnel1_psk}"
EOF
chmod 600 /etc/ipsec.d/aws.secrets

# 4. Create Connection definition file (updated from painful Strongswan to Libreswan)
cat << 'EOF' > /etc/ipsec.d/aws.conf
conn aws-tunnel1
    auto=start
    keyingtries=%forever
    type=tunnel
    ikev2=insist
    authby=secret
    left=%defaultroute
    leftid=${eip_public_ip}
    right=${tunnel1_addr}
    leftsubnet=${onprem_cidr}
    rightsubnet=${aws_cidr}
    ike=aes256-sha256-modp2048
    esp=aes256-sha256
    ikelifetime=28800s
    salifetime=3600s
    dpdaction=restart
    dpddelay=30
EOF

# 5. Start Libreswan
systemctl enable --now ipsec