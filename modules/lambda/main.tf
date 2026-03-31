variable "function_name"       { type = string }
variable "source_file"         { type = string }
variable "dynamodb_table_name" { type = string }
variable "dynamodb_table_arn"  { type = string }
variable "reports_bucket"      { type = string }
variable "reports_bucket_arn"  { type = string }

data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = var.source_file
  output_path = "${path.module}/app.zip"
}

resource "aws_iam_role" "lambda_exec" {
  name = "${var.function_name}_role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{ Action = "sts:AssumeRole", Effect = "Allow", Principal = { Service = "lambda.amazonaws.com" } }]
  })
}

resource "aws_iam_role_policy" "combined_access" {
  name = "lambda_access_policy"
  role = aws_iam_role.lambda_exec.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { 
        Effect = "Allow", 
        Action = ["dynamodb:Scan", "dynamodb:GetItem", "dynamodb:PutItem"], 
        Resource = [var.dynamodb_table_arn] 
      },
      { 
        Effect = "Allow", 
        Action = ["s3:PutObject", "s3:GetObject"], 
        Resource = ["${var.reports_bucket_arn}/*"] 
      },
      { 
        Effect = "Allow", 
        Action = ["polly:SynthesizeSpeech"], 
        Resource = ["*"] # AI-сервіси зазвичай не мають ресурсних ARN
      },
      { 
        Effect = "Allow", 
        Action = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"], 
        Resource = ["*"] 
      }
    ]
  })
}

resource "aws_lambda_function" "main" {
  filename         = data.archive_file.lambda_zip.output_path
  function_name    = var.function_name
  role             = aws_iam_role.lambda_exec.arn
  handler          = "app.handler"
  runtime          = "python3.12"
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  
  environment {
    variables = {
      TABLE_NAME     = var.dynamodb_table_name
      REPORTS_BUCKET = var.reports_bucket
    }
  }
}

output "lambda_arn" { value = aws_lambda_function.main.arn }
output "invoke_arn" { value = aws_lambda_function.main.invoke_arn }
output "function_name" { value = aws_lambda_function.main.function_name }