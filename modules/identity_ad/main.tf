# --------------------------------------------------------------------------------------------------
# 1. Bot IAM Permissions
# --------------------------------------------------------------------------------------------------
resource "aws_iam_policy" "bot_role_policy" {
    policy = jsonencode({
        Version   = "2012-10-17"
        Statement = [{
            Effect = "Allow",
            Action = [
            "ec2:RevokeSecurityGroupIngress", 
            "logs:CreateLogGroup", 
            "logs:CreateLogStream", 
            "logs:PutLogEvents"
            ],
            Resource  = "*"
            Condition = {
                "ArnLike" = {
                    "ec2:Vpc" : "arn:aws:ec2:${var.aws_region}:${var.aws_account_id}:vpc/*"
                }
            }
        }]
    })
}

resource "aws_iam_role" "bot_execution_role" {
    name = "${var.project_prefix}-remediation-bot-role"
    assume_role_policy = jsonencode({
        Version     = "2012-10-17"
        Statement   = [{
            Effect    = "Allow",
            Principal = {
                Service = "lambda.amazonaws.com"
            },
            Action    = "sts:AssumeRole"
        }]
    })
}

resource "aws_iam_policy_attachment" "bot_role_attachment" {
    name       = "${var.project_prefix}-remediation-bot-role-policy-attachment" 
    policy_arn = aws_iam_policy.bot_role_policy.arn
    roles      = [ aws_iam_role.bot_execution_role.name ]
}