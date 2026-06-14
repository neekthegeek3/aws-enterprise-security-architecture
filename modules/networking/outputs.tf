output "hub_vpc_id" {
    value = aws_vpc.hub.id
    description = "The ID of the Hub VPC"
}

output "spoke_a_vpc_id" {
    value = aws_vpc.spoke_a.id
    description = "The ID of the Hub VPC"
}

output "spoke_b_vpc_id" {
    value = aws_vpc.spoke_b.id
    description = "The ID of the Hub VPC"
}

output "transit_gateway_id" {
    value = aws_ec2_transit_gateway.main.id
    description = "The ID of the central Transit Gateway"
}

output "transit_gateway_route_table_id" {
    value = aws_ec2_transit_gateway.main.association_default_route_table_id
    description = "The ID of the central Transit Gateway Route Table"
}