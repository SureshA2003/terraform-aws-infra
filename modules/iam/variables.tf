variable "env"            { type = string }
variable "account_id"     { type = string }
variable "app_bucket_name" { type = string }
variable "github_org"     { type = string }
variable "github_repo"    { type = string }
variable "tags"           { type = map(string); default = {} }
