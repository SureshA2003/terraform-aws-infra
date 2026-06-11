variable "env"                    { type = string }
variable "autoscaling_group_name" { type = string }
variable "db_instance_id"        { type = string }
variable "alb_arn_suffix"        { type = string; default = "" }
variable "alert_email"           { type = string; default = "" }
variable "tags"                  { type = map(string); default = {} }
