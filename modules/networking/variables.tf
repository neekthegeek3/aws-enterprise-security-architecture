variable "project_prefix" {
    type = string
    description = "The prefix for naming resources"
}

variable "hub_vpc_cidr" {
    type = string
    description = "The CIDR block for the Hub VPC"
}

variable "hub_pvt_subnets" {
    type = map(object({
        cidr_block        = string
        availability_zone = string
    }))
}

variable "hub_pub_subnets" {
    type = map(object({
        cidr_block        = string
        availability_zone = string
    }))
}

variable "spoke_a_vpc_cidr" {
    type = string
    description = "CIDR block for Spoke A (App Environment)"
}

variable "spoke_a_pvt_subnets" {
    type = map(object({
        cidr_block        = string
        availability_zone = string
    }))
}

variable "spoke_a_pub_subnets" {
    type = map(object({
        cidr_block        = string
        availability_zone = string
    }))
}

variable "spoke_b_vpc_cidr" {
    type = string
    description = "CIDR block for Spoke B (App Environment)"
} 

variable "spoke_b_pvt_subnets" {
    type = map(object({
        cidr_block        = string
        availability_zone = string
    }))
}

variable "spoke_b_pub_subnets" {
    type = map(object({
        cidr_block        = string
        availability_zone = string
    }))
}

variable "onprem_cidr" {
    type = string
    description = "CIDR block for the On-Premises VPC"
}