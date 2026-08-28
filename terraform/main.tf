terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }

  backend "s3" {
    bucket = "terraform-state-269829599793-269829599793-eu-north-1-an"
    key    = "terraform.tfstate"
    region = "eu-north-1"
  }


}

provider "aws" {
  region = "eu-north-1"
}


resource "aws_s3_bucket" "lambda_bucket" {
  bucket = "lambda-s3-python-269829599793"
}



resource "aws_iam_role" "lambda_role" {
  name = "lambda-s3-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "lambda.amazonaws.com"
      }

      Action = "sts:AssumeRole"
    }]
  })
}


resource "aws_iam_policy" "lambda_s3_read" {
  name = "lambda-s3-read-policy"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Action = "s3:GetObject"

      Resource = "${aws_s3_bucket.lambda_bucket.arn}/*"
    }]
  })
}


resource "aws_iam_role_policy_attachment" "lambda_s3_read" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_s3_read.arn
}


resource "aws_lambda_function" "lambda_function" {
  function_name = "lambda-s3-python"
  runtime       = "python3.12"
  handler       = "lambda_function.lambda_handler"

  role = aws_iam_role.lambda_role.arn

  filename         = "../lambda/lambda.zip"
  source_code_hash = filebase64sha256("../lambda/lambda.zip")
}


resource "aws_lambda_permission" "allow_s3" {
  statement_id   = "s3-invoke-lambda"
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.lambda_function.function_name
  principal      = "s3.amazonaws.com"
  source_arn     = aws_s3_bucket.lambda_bucket.arn
  source_account = "269829599793"
}


resource "aws_s3_bucket_notification" "lambda_trigger" {
  bucket = aws_s3_bucket.lambda_bucket.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.lambda_function.arn
    events              = ["s3:ObjectCreated:*"]
  }
}


resource "aws_cloudwatch_log_group" "lambda_logs" {
  name = "/aws/lambda/lambda-s3-python"
}