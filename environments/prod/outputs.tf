output "vpc_id"            { value = module.vpc.vpc_id }
output "public_subnets"    { value = module.vpc.public_subnet_ids }
output "private_subnets"   { value = module.vpc.private_subnet_ids }
output "db_endpoint"       { value = module.rds.db_endpoint }
output "s3_bucket"         { value = module.s3.bucket_id }
output "asg_name"          { value = module.ec2.autoscaling_group_name }
