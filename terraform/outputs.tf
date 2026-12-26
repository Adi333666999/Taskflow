output "ec2_public_ip" {
  description = "Public IP address of the TaskFlow EC2 instance"
  value       = module.ec2.public_ip
}

output "rds_endpoint" {
  description = "PostgreSQL RDS endpoint"
  value       = module.rds.db_endpoint
}

output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}
