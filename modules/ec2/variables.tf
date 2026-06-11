variable "env"               { type = string }
variable "vpc_id"            { type = string }
variable "private_subnet_ids" { type = list(string) }
variable "instance_type"     { type = string; default = "t3.micro" }
variable "key_name"          { type = string }
variable "root_volume_size"  { type = number; default = 20 }
variable "desired_capacity"  { type = number; default = 1 }
variable "min_size"          { type = number; default = 1 }
variable "max_size"          { type = number; default = 3 }
variable "allowed_ssh_cidrs" { type = list(string); default = ["10.0.0.0/8"] }
variable "tags"              { type = map(string); default = {} }
