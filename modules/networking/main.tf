# --------------------------------------------------------------------------------------------------
# 1. VPC Creations
# --------------------------------------------------------------------------------------------------
resource "aws_vpc" "hub" {
    cidr_block = var.hub_vpc_cidr
    enable_dns_support = true
    enable_dns_hostnames = true
    tags = { Name = "${var.project_prefix}-hub-vpc" }
}

resource "aws_vpc" "spoke_a" {
    cidr_block = var.spoke_a_vpc_cidr
    enable_dns_support = true
    enable_dns_hostnames = true
    tags = { Name = "${var.project_prefix}-spoke-a-vpc" }
}

resource "aws_vpc" "spoke_b" {
    cidr_block = var.spoke_b_vpc_cidr
    enable_dns_support = true
    enable_dns_hostnames = true
    tags = { Name = "${var.project_prefix}-spoke-b-vpc" }
}

# --------------------------------------------------------------------------------------------------
# 2. Subnet Creations
# --------------------------------------------------------------------------------------------------
resource "aws_subnet" "hub_private" {
    for_each = var.hub_pvt_subnets
    vpc_id = aws_vpc.hub.id
    cidr_block = each.value.cidr_block
    availability_zone = each.value.availability_zone
    tags = { Name = "${var.project_prefix}-${each.key}" }
}

resource "aws_subnet" "hub_public" {
    for_each = var.hub_pub_subnets
    vpc_id = aws_vpc.hub.id
    cidr_block = each.value.cidr_block
    availability_zone = each.value.availability_zone
    tags = { Name = "${var.project_prefix}-${each.key}" }
}

resource "aws_subnet" "spoke_a_private" {
    for_each = var.spoke_a_pvt_subnets
    vpc_id = aws_vpc.spoke_a.id
    cidr_block = each.value.cidr_block
    availability_zone = each.value.availability_zone
    tags = { Name = "${var.project_prefix}-${each.key}" }
}

resource "aws_subnet" "spoke_b_private" {
    for_each = var.spoke_b_pvt_subnets
    vpc_id = aws_vpc.spoke_b.id
    cidr_block = each.value.cidr_block
    availability_zone = each.value.availability_zone
    tags = { Name = "${var.project_prefix}-${each.key}" }
}

resource "aws_subnet" "spoke_a_public" {
    for_each = var.spoke_a_pub_subnets
    vpc_id = aws_vpc.spoke_a.id
    cidr_block = each.value.cidr_block
    availability_zone = each.value.availability_zone
    tags = { Name = "${var.project_prefix}-${each.key}" }
}

resource "aws_subnet" "spoke_b_public" {
    for_each = var.spoke_b_pub_subnets
    vpc_id = aws_vpc.spoke_b.id
    cidr_block = each.value.cidr_block
    availability_zone = each.value.availability_zone
    tags = { Name = "${var.project_prefix}-${each.key}" }
}

# --------------------------------------------------------------------------------------------------
# 3. AWS Transit Gateway
# --------------------------------------------------------------------------------------------------
resource "aws_ec2_transit_gateway" "main" {
    description = "Central TGW for Hub and Spoke Architecture"
    default_route_table_association = "enable"
    default_route_table_propagation = "enable"
    tags = { Name = "${var.project_prefix}-tgw" }
}

# --------------------------------------------------------------------------------------------------
# 4. TGW VPC Attachments
# --------------------------------------------------------------------------------------------------

resource "aws_ec2_transit_gateway_vpc_attachment" "hub" {
    subnet_ids = [ for subnet in aws_subnet.hub_private : subnet.id ]
    transit_gateway_id = aws_ec2_transit_gateway.main.id
    vpc_id = aws_vpc.hub.id
    tags = { Name = "${var.project_prefix}-tgw-attach-hub" }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "spoke_a" {
    subnet_ids = [ for subnet in aws_subnet.spoke_a_private : subnet.id ]
    transit_gateway_id = aws_ec2_transit_gateway.main.id
    vpc_id = aws_vpc.spoke_a.id
    tags = { Name = "${var.project_prefix}-tgw-attach-spoke-a" }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "spoke_b" {
    subnet_ids = [ for subnet in aws_subnet.spoke_b_private : subnet.id ]
    transit_gateway_id = aws_ec2_transit_gateway.main.id
    vpc_id = aws_vpc.spoke_b.id
    tags = { Name = "${var.project_prefix}-tgw-attach-spoke-b" }
}
# --------------------------------------------------------------------------------------------------
# 5. Routing Logic
# --------------------------------------------------------------------------------------------------

# 5a. Routing Logic (Spoke A Routing Logic)
resource "aws_route_table" "spoke_a_rt" {
    vpc_id = aws_vpc.spoke_a.id

    # Send all non-local traffic to the Transit Gateway
    route {
        cidr_block = "0.0.0.0/0"
        transit_gateway_id = aws_ec2_transit_gateway.main.id
    }

    tags = { Name = "${var.project_prefix}-spoke-a-rt" }
}

resource "aws_route_table_association" "spoke_a" {
    for_each = var.spoke_a_pvt_subnets
    subnet_id = aws_subnet.spoke_a_private[each.key].id
    route_table_id = aws_route_table.spoke_a_rt.id
}

# 5b. Routing Logic (Spoke B Routing Logic)
resource "aws_route_table" "spoke_b_rt" {
    vpc_id = aws_vpc.spoke_b.id

    # Send all non-local traffic to the Transit Gateway
    route {
        cidr_block = "0.0.0.0/0"
        transit_gateway_id = aws_ec2_transit_gateway.main.id
    }

    tags = { Name = "${var.project_prefix}-spoke-b-rt" }
}

resource "aws_route_table_association" "spoke_b" {
    for_each = var.spoke_b_pvt_subnets
    subnet_id = aws_subnet.spoke_b_private[each.key].id
    route_table_id = aws_route_table.spoke_b_rt.id
}

# 5c. Routing Logic (Hub Routing)
resource "aws_route_table" "hub_rt" {
    vpc_id = aws_vpc.hub.id

    # Route to Spoke A
    route {
        cidr_block = var.spoke_a_vpc_cidr
        transit_gateway_id = aws_ec2_transit_gateway.main.id
    }

    # Route to Spoke B
    route {
        cidr_block = var.spoke_b_vpc_cidr
        transit_gateway_id = aws_ec2_transit_gateway.main.id
    }

    # Route to Onprem
    route {
        cidr_block = var.onprem_cidr
        transit_gateway_id = aws_ec2_transit_gateway.main.id
    }

    tags = { Name = "${var.project_prefix}-hub-rt" }
}

resource "aws_route_table_association" "hub" {
    for_each = var.hub_pvt_subnets
    subnet_id = aws_subnet.hub_private[each.key].id
    route_table_id = aws_route_table.hub_rt.id
}