data "archive_file" "lambda_zip" {
    type = "zip"
    source_dir = "${path.module}/../../src"
    output_path = "${path.module}/lambda_function_payload.zip"
}

resource "aws_lambda_function" "remediation_bot" {
    filename = "${path.module}/lambda_function_payload.zip"
    function_name = "${var.project_prefix}-remediation-bot"
    role = var.bot_execution_role
    handler = "app.lambda_handler"
    runtime = "python3.13"
    source_code_hash = data.archive_file.lambda_zip.output_base64sha256
}

resource "aws_lambda_permission" "allow_eventbridge" {
    statement_id = "AllowExecutionFromEventbridge"
    action = "lambda:InvokeFunction"
    function_name = aws_lambda_function.remediation_bot.function_name
    principal = "events.amazonaws.com"
    source_arn = aws_cloudwatch_event_rule.event_pattern.arn
}

resource "aws_cloudwatch_event_rule" "event_pattern" {
    name = "security-automation-rule"
    event_pattern = jsonencode({
        detail-type = ["AWS API Call via CloudTrail"]
        source = ["aws.ec2"]
        detail = { "eventName" = ["AuthorizeSecurityGroupIngress"] }
    })
}

resource "aws_cloudwatch_event_target" "cloudtrail" {
    rule = aws_cloudwatch_event_rule.event_pattern.name
    arn = aws_lambda_function.remediation_bot.arn
}

