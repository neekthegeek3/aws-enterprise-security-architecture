# --------------------------------------------------------------------------------------------------
# 1. VPC Creation
# --------------------------------------------------------------------------------------------------
resource "aws_vpc" "onprem_vpc" {
    cidr_block = var.onprem_cidr
    enable_dns_hostnames = true
    enable_dns_support = true
    tags = { Name = "${var.project_prefix}-onprem-vpc" }
}

resource "aws_internet_gateway" "onprem_igw" {
    vpc_id = aws_vpc.onprem_vpc.id
    tags = { Name = "${var.project_prefix}-onprem-igw" }
}

# --------------------------------------------------------------------------------------------------
# 2. Subnet Creations
# --------------------------------------------------------------------------------------------------

resource "aws_subnet" "onprem_private" {
    for_each = var.onprem_pvt_subnets
    vpc_id = aws_vpc.onprem_vpc.id
    cidr_block = each.value.cidr_block
    availability_zone = each.value.availability_zone
    tags = { Name = "${var.project_prefix}-${each.key}"}
}

resource "aws_subnet" "onprem_public" {
    for_each = var.onprem_pub_subnets
    vpc_id = aws_vpc.onprem_vpc.id
    cidr_block = each.value.cidr_block
    availability_zone = each.value.availability_zone
    tags = { Name = "${var.project_prefix}-${each.key}"}
}

# --------------------------------------------------------------------------------------------------
# 3. Connection to the Transit Gateway
# --------------------------------------------------------------------------------------------------

resource "aws_eip" "onprem_static_ip" {
    domain = "vpc"
}

#resource "aws_vpn_gateway" "onprem_vgw" {
#    vpc_id = var.hub_vpc_id
#    tags = { Name = "${var.project_prefix}-vgw" }
#}

resource "aws_customer_gateway" "onprem_cgw" {
    type = "ipsec.1"
    bgp_asn = "65000"
    ip_address = aws_eip.onprem_static_ip.public_ip
    tags = { Name = "${var.project_prefix}-onprem-tgw" }
}

resource "aws_vpn_connection" "tgw_vpn" {
    transit_gateway_id = var.transit_gateway_id
    customer_gateway_id = aws_customer_gateway.onprem_cgw.id
    type = "ipsec.1"
    static_routes_only = true
    tags = { Name = "${var.project_prefix}-tgw-vpn-connection" }
}

#resource "aws_ec2_transit_gateway_vpn_attachment" "tgw_vpn" {
#    transit_gateway_id = var.transit_gateway_id
#    vpn_connection_id = aws_vpn_connection.tgw_vpn.id
#    tags = { Name = "${var.project_prefix}-tgw-vpc-attach"}
#}


# --------------------------------------------------------------------------------------------------
# 4. The strongSwan Appliance
# --------------------------------------------------------------------------------------------------

data "aws_ami" "al2023" {
    most_recent = true
    owners = ["amazon"]
    filter {
        name = "name"
        values = ["al2023-ami-*-x86_64"]
    }
}

resource "aws_security_group" "vpn_appliance" {
    name = "allow_strongSwan"
    vpc_id = aws_vpc.onprem_vpc.id
    description = "Allow strongSwan Appliance"

    tags = {
        Name = "${var.project_prefix}-strongSwan-sg"
    }

}

resource "aws_vpc_security_group_ingress_rule" "allow_udp500" {
    security_group_id = aws_security_group.vpn_appliance.id
    cidr_ipv4 = "${aws_vpn_connection.tgw_vpn.tunnel1_address}/32"
    ip_protocol = "udp"
    from_port = 500
    to_port = 500
}

resource "aws_vpc_security_group_ingress_rule" "allow_udp4500" {
    security_group_id = aws_security_group.vpn_appliance.id
    cidr_ipv4 = "${aws_vpn_connection.tgw_vpn.tunnel1_address}/32"
    ip_protocol = "udp"
    from_port = 4500
    to_port = 4500
}

resource "aws_vpc_security_group_ingress_rule" "allow_icmp" {
    security_group_id = aws_security_group.vpn_appliance.id
    cidr_ipv4 = "10.0.0.0/8"
    ip_protocol = "icmp"
    from_port = -1
    to_port = -1
}

resource "aws_vpc_security_group_ingress_rule" "allow_ssh" {
    security_group_id = aws_security_group.vpn_appliance.id
    cidr_ipv4 = "122.3.185.123/32"
    ip_protocol = "tcp"
    from_port = 22
    to_port = 22
}
resource "aws_vpc_security_group_egress_rule" "allow_" {
    security_group_id = aws_security_group.vpn_appliance.id
    cidr_ipv4 = "0.0.0.0/0"
    ip_protocol = "-1"
}

resource "aws_instance" "vpn_appliance" {
    ami = data.aws_ami.al2023.id
    instance_type = "t3.micro"
    subnet_id = aws_subnet.onprem_public["onprem-pub-2a"].id
    vpc_security_group_ids = [aws_security_group.vpn_appliance.id]

    source_dest_check = false

    user_data = templatefile("${path.module}/templates/libreswan.sh.tpl", {
        tunnel1_addr    = aws_vpn_connection.tgw_vpn.tunnel1_address
        tunnel1_psk     = aws_vpn_connection.tgw_vpn.tunnel1_preshared_key
        eip_public_ip   = aws_eip.onprem_static_ip.public_ip
        onprem_cidr     = var.onprem_cidr
        aws_cidr        = var.aws_cidr
    })

    tags = { Name = "${var.project_prefix}-vpn-appliance" }
}

resource "aws_eip_association" "appliance" {
    instance_id = aws_instance.vpn_appliance.id
    allocation_id = aws_eip.onprem_static_ip.id
}

# --------------------------------------------------------------------------------------------------
# 5. Routing Logic
# --------------------------------------------------------------------------------------------------

resource "aws_route_table" "onprem_rt" {
    vpc_id = aws_vpc.onprem_vpc.id
    tags = { Name = "${var.project_prefix}-onprem-rt"}
}

resource "aws_route_table" "onprem_public_rt" {
    vpc_id = aws_vpc.onprem_vpc.id

    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.onprem_igw.id
    }
    tags = { Name = "${var.project_prefix}-onprem-public-rt"}
}

resource "aws_route_table_association" "onprem_public" {
    for_each = var.onprem_pub_subnets
    subnet_id = aws_subnet.onprem_public[each.key].id
    route_table_id = aws_route_table.onprem_public_rt.id
}

#resource "aws_route" "onprem_default_route" {
#    route_table_id = aws_route_table.onprem_rt.id
#    destination_cidr_block = "0.0.0.0/0"
#    transit_gateway_id = var.transit_gateway_id
#    
#    depends_on = [aws_ec2_transit_gateway_vpn_attachment.tgw_vpn]
#}

resource "aws_ec2_transit_gateway_route" "to_onprem" {
    destination_cidr_block = var.onprem_cidr
    transit_gateway_attachment_id = aws_vpn_connection.tgw_vpn.transit_gateway_attachment_id
    transit_gateway_route_table_id = var.transit_gateway_route_table_id
}

resource "aws_route" "onprem_to_aws" {
    route_table_id = aws_route_table.onprem_rt.id
    destination_cidr_block = var.hub_vpc_cidr
    network_interface_id = aws_instance.vpn_appliance.primary_network_interface_id
}