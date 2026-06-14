output "bot_execution_role" {
    value = aws_iam_role.bot_execution_role.arn
    description = "The ARN of the bot execution role"
}