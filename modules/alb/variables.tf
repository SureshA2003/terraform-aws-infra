variable "env"                    { type = string }
variable "vpc_id"                 { type = string }
variable "public_subnet_ids"      { type = list(string) }
variable "autoscaling_group_name" { type = string }
variable "health_check_path"      { type = string; default = "/health" }
variable "certificate_arn"        { type = string; default = "" }
variable "access_log_bucket"      { type = string; default = "" }
variable "tags"                   { type = map(string); default = {} }
