variable "env"                    { type = string }
variable "vpc_id"                 { type = string }
variable "private_subnet_ids"     { type = list(string) }
variable "allowed_security_groups" { type = list(string) }
variable "instance_class"         { type = string; default = "db.t3.micro" }
variable "allocated_storage"      { type = number; default = 20 }
variable "db_name"                { type = string }
variable "db_username"            { type = string }
variable "db_password"            { type = string; sensitive = true }
variable "multi_az"               { type = bool; default = false }
variable "deletion_protection"    { type = bool; default = false }
variable "tags"                   { type = map(string); default = {} }
