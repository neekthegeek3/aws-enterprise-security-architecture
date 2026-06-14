module "networking" {
  source = "./modules/networking"
  project_prefix = var.project_prefix
  spoke_a_vpc_cidr = var.spoke_a_vpc_cidr
  spoke_b_vpc_cidr = var.spoke_b_vpc_cidr
  spoke_a_pvt_subnets = var.spoke_a_pvt_subnets
  spoke_b_pvt_subnets = var.spoke_b_pvt_subnets
  spoke_a_pub_subnets = var.spoke_a_pub_subnets
  spoke_b_pub_subnets = var.spoke_b_pub_subnets
  hub_vpc_cidr = var.hub_vpc_cidr
  hub_pvt_subnets = var.hub_pvt_subnets
  hub_pub_subnets = var.hub_pub_subnets
  onprem_cidr = var.onprem_cidr  
}

module "hybrid_connectivity" {
    source = "./modules/hybrid_connectivity"
    project_prefix = var.project_prefix
    transit_gateway_id = module.networking.transit_gateway_id
    hub_vpc_id = module.networking.hub_vpc_id
    hub_vpc_cidr = var.hub_vpc_cidr
    onprem_cidr = var.onprem_cidr
    aws_cidr = var.aws_cidr
    onprem_pvt_subnets = var.onprem_pvt_subnets
    onprem_pub_subnets = var.onprem_pub_subnets
    transit_gateway_route_table_id = module.networking.transit_gateway_route_table_id
    depends_on = [module.networking]
}

module "immutable_storage" {
  source = "./modules/immutable_storage"
  project_prefix = var.project_prefix
  company_name = var.company_name
}

module "identity_ad" {
  source = "./modules/identity_ad"
  aws_region = var.aws_region
  project_prefix = var.project_prefix
  aws_account_id = data.aws_caller_identity.current.account_id

}

module "security_automation" {
  source = "./modules/security_automation"
  project_prefix = var.project_prefix
  aws_region = var.aws_region
  bot_execution_role = module.identity_ad.bot_execution_role
}