locals {
  name_prefix  = "${var.project_name}-${var.environment}"
  database_url = "postgresql://${var.db_username}:${var.db_password}@${module.rds.db_endpoint}/${var.db_name}"
}

module "vpc" {
  source               = "./modules/vpc"
  project_name         = local.name_prefix
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  azs                  = var.azs
}

module "security" {
  source       = "./modules/security"
  project_name = local.name_prefix
  vpc_id       = module.vpc.vpc_id
}

module "rds" {
  source             = "./modules/rds"
  project_name       = local.name_prefix
  private_subnet_ids = module.vpc.private_subnet_ids
  rds_sg_id          = module.security.rds_sg_id
  db_name            = var.db_name
  db_username        = var.db_username
  db_password        = var.db_password
  db_instance_class  = var.db_instance_class
}

module "ec2" {
  source           = "./modules/ec2"
  project_name     = local.name_prefix
  ami_id           = var.ami_id
  instance_type    = var.instance_type
  public_subnet_id = module.vpc.public_subnet_ids[0]
  ec2_sg_id        = module.security.ec2_sg_id
  docker_image     = var.docker_image
  database_url     = local.database_url
}
