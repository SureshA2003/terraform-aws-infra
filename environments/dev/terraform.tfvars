aws_region           = "us-east-1"
vpc_cidr             = "10.10.0.0/16"
public_subnet_cidrs  = ["10.10.1.0/24", "10.10.2.0/24"]
private_subnet_cidrs = ["10.10.11.0/24", "10.10.12.0/24"]
azs                  = ["us-east-1a", "us-east-1b"]
ec2_instance_type    = "t3.micro"
rds_instance_class   = "db.t3.micro"
key_name             = "dev-keypair"
db_name              = "appdb"
db_username          = "dbadmin"
# db_password set via TF_VAR_db_password env variable — never commit secrets!
