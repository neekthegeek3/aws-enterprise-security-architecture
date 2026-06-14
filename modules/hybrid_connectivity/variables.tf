variable "project_prefix" {
    type = string
    description = "The prefix used for naming resources"
}

variable "onprem_cidr" {
    type = string
    description = "The CIDR block for the staged On-prem server"
}

variable "onprem_pub_subnets" {
    type = map(object({
        cidr_block        = string
        availability_zone = string
    }))
}

variable "onprem_pvt_subnets" {
    type = map(object({
        cidr_block        = string
        availability_zone = string
    }))
}

variable "transit_gateway_id" {
    type = string
    description = "The ID of the Transit Gateway to use for connectivity"
}

variable "hub_vpc_id" {
    type = string
    description = "The ID of the Hub VPC"
}

variable "hub_vpc_cidr" {
    type = string
    description = "The CIDR block for the Hub VPC"
}

variable "transit_gateway_route_table_id" {
    type = string
    description = "The ID of the Transit Gateway Route Table to use for connectivity"
}

variable "aws_cidr" {
    type = string
    description = "AWS CIDR Block"
}