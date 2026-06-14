variable "company_name" {
    type = string
}

variable "project_prefix" {
    type = string
}

variable "spoke_a_vpc_cidr" {
    type = string
}

variable "spoke_b_vpc_cidr" {
    type = string
}

variable "spoke_a_pvt_subnets" {
    type = map(object({
        cidr_block = string
        availability_zone = string
    }))
}

variable "spoke_b_pvt_subnets" {
    type = map(object({
        cidr_block = string
        availability_zone = string
    }))
}

variable "spoke_a_pub_subnets" {
    type = map(object({
        cidr_block = string
        availability_zone = string
    }))
}

variable "spoke_b_pub_subnets" {
    type = map(object({
        cidr_block = string
        availability_zone = string
    }))
}

variable "hub_vpc_cidr" {
    type = string
}

variable "hub_pvt_subnets" {
    type = map(object({
        cidr_block = string
        availability_zone = string
    }))
}

variable "hub_pub_subnets" {
    type = map(object({
        cidr_block = string
        availability_zone = string
    }))
}


variable "aws_region" {
    type = string
}

variable "onprem_cidr" {
    type = string
}

variable "onprem_pvt_subnets" {
    type = map(object({
        cidr_block = string
        availability_zone = string
    }))
}

variable "onprem_pub_subnets" {
    type = map(object({
        cidr_block = string
        availability_zone = string
    }))
}

variable "aws_cidr" {
    type = string
    description = "AWS CIDR Block"
}

data "aws_caller_identity" "current" {}