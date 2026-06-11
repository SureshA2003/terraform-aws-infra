variable "aws_region"           { type = string; default = "us-east-1" }
variable "vpc_cidr"             { type = string }
variable "public_subnet_cidrs"  { type = list(string) }
variable "private_subnet_cidrs" { type = list(string) }
variable "azs"                  { type = list(string) }
variable "ec2_instance_type"    { type = string; default = "t3.micro" }
variable "rds_instance_class"   { type = string; default = "db.t3.micro" }
variable "key_name"             { type = string }
variable "db_name"              { type = string }
variable "db_username"          { type = string }
variable "db_password"          { type = string; sensitive = true }
