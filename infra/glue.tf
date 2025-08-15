
resource "aws_glue_job" "nfl_team_season_total" {
  provider    = aws.dev
  name        = "nfl_team_season_total"
  description = "NFL team season totals aggregation"
  role_arn    = aws_iam_role.glue_job_role.arn

  command {
    name = "pythonshell"
    python_version  = "3.9"
    script_location = "s3://${aws_s3_bucket.quackpipe_bucket.id}/scripts/nfl_team_season_total.py"
  }

  # Glue 4.0 provides Python 3.9 runtime (Glue 3.0 used Python 3.7); update for requested Python 3.9
  # Note: glue_version omitted intentionally. For Python shell jobs some regions reject glue_version values (3.0/4.0) with InvalidInputException.
  max_capacity      = 0.0625
  timeout           = 2880
  max_retries       = 0
  number_of_workers = null
  worker_type       = null

  default_arguments = {
    "--job-language"                     = "python"
    "--extra-py-files"                   = "s3://${aws_s3_bucket.quackpipe_bucket.id}/${var.glue_artifacts_prefix}/quackpipe-0.1.0-py3-none-any.whl"
    "--data_collections"                 = "nfl"
    "--bucket"                           = aws_s3_bucket.quackpipe_bucket.id
    "--enable-continuous-cloudwatch-log" = "true"
  }

  # IAM role policies are attached before job creation.
  depends_on = [
    aws_iam_role_policy_attachment.glue_service_role,
    aws_iam_role_policy_attachment.glue_job_policy_attachment,
    aws_s3_object.nfl_team_season_total_script,
    aws_s3_object.quackpipe_wheel
  ]

  tags = {
    Environment = "dev"
    Project     = "quackpipe"
    JobType     = "python-shell"
  }
}

# Upload Glue job script from local repo into S3
resource "aws_s3_object" "nfl_team_season_total_script" {
  provider     = aws.dev
  bucket       = aws_s3_bucket.quackpipe_bucket.id
  key          = "${var.glue_artifacts_prefix}/nfl_team_season_total.py"
  source       = var.glue_job_script_path
  etag         = filemd5(var.glue_job_script_path)
  content_type = "text/x-python"

  tags = {
    Environment = "dev"
    Project     = "quackpipe"
    Artifact    = "glue-script"
  }
}

# Upload wheel artifact to S3 for Glue extra py files
resource "aws_s3_object" "quackpipe_wheel" {
  provider     = aws.dev
  bucket       = aws_s3_bucket.quackpipe_bucket.id
  key          = "${var.glue_artifacts_prefix}/quackpipe-0.1.0-py3-none-any.whl"
  source       = var.glue_job_wheel_path
  etag         = filemd5(var.glue_job_wheel_path)
  content_type = "application/octet-stream"

  tags = {
    Environment = "dev"
    Project     = "quackpipe"
    Artifact    = "glue-wheel"
  }
}