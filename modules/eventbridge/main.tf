variable "schedule_name"      { type = string }
variable "lambda_arn"         { type = string }
variable "schedule_expression" { type = string } # Наприклад: "cron(0 9 ? * MON *)"

resource "aws_iam_role" "scheduler" {
  name = "${var.schedule_name}_role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{ Action = "sts:AssumeRole", Effect = "Allow", Principal = { Service = "scheduler.amazonaws.com" } }]
  })
}

resource "aws_iam_role_policy" "invoke_lambda" {
  name = "invoke_lambda_policy"
  role = aws_iam_role.scheduler.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = "lambda:InvokeFunction", Resource = [var.lambda_arn] }]
  })
}

resource "aws_scheduler_schedule" "main" {
  name                = var.schedule_name
  schedule_expression = var.schedule_expression

  # Додаємо цей обов'язковий блок:
  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = var.lambda_arn
    role_arn = aws_iam_role.scheduler.arn
  }
}