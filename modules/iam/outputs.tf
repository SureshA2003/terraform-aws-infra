output "ec2_instance_profile_name" { value = aws_iam_instance_profile.ec2.name }
output "ec2_instance_profile_arn"  { value = aws_iam_instance_profile.ec2.arn }
output "ec2_role_arn"              { value = aws_iam_role.ec2_instance_role.arn }
output "deploy_role_arn"           { value = aws_iam_role.terraform_deploy_role.arn }
