provider "aws" { region = "eu-central-1" }

locals {
  prefix = "shpak-artem-23" 
}

module "database" {
  source     = "../../modules/dynamodb"
  table_name = "${local.prefix}-table"
}

resource "aws_s3_bucket" "reports" {
  bucket = "${local.prefix}-reports-storage"
}

module "backend" {
  source              = "../../modules/lambda"
  function_name       = "${local.prefix}-report-generator"
  source_file         = "../../src/app.py"
  dynamodb_table_name = module.database.table_name
  dynamodb_table_arn  = module.database.table_arn
  reports_bucket      = aws_s3_bucket.reports.id
  reports_bucket_arn  = aws_s3_bucket.reports.arn
}

module "api_gateway" {
  source               = "../../modules/api_gateway"
  api_name             = "${local.prefix}-http-api"
  lambda_invoke_arn     = module.backend.invoke_arn
  lambda_function_name  = module.backend.function_name
}

module "scheduler" {
  source              = "../../modules/eventbridge"
  schedule_name       = "${local.prefix}-weekly-trigger"
  lambda_arn          = module.backend.lambda_arn
  schedule_expression = "cron(0 9 ? * MON *)" # Щопонеділка о 09:00 [cite: 198]
}

output "latest_report_url" {
  value = module.api_gateway.latest_report_url
}

output "audio_report_url" {
  value = module.api_gateway.audio_report_url
}