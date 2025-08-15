# Create the Glue Job IAM Role in the new account
resource "aws_iam_role" "glue_job_role" {
  provider = aws.dev
  name     = var.glue_role

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Principal = {
          Service = "glue.amazonaws.com"
        }
        Effect = "Allow"
      },
    ]
  })

  depends_on = [aws_organizations_account.dev_quackpipe_account]
}

# Custom policy for Glue job specific permissions
resource "aws_iam_policy" "glue_job_policy" {
  provider = aws.dev
  name     = "glue-job-s3-cloudwatch-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject"
        ]
        Resource = [
          "arn:aws:s3:::${aws_s3_bucket.quackpipe_bucket.id}/*",
          "arn:aws:s3:::aws-glue-*/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket"
        ]
        Resource = [
          "arn:aws:s3:::${aws_s3_bucket.quackpipe_bucket.id}",
          "arn:aws:s3:::aws-glue-*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:/aws-glue/*"
      },
      {
        Effect = "Allow"
        Action = [
          "glue:GetJob",
          "glue:GetJobRun",
          "glue:GetJobRuns"
        ]
        Resource = "*"
      }
    ]
  })
}

# Attach AWS managed Glue service role policy
resource "aws_iam_role_policy_attachment" "glue_service_role" {
  provider   = aws.dev
  role       = aws_iam_role.glue_job_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

# Attach custom policy to Glue role
resource "aws_iam_role_policy_attachment" "glue_job_policy_attachment" {
  provider   = aws.dev
  role       = aws_iam_role.glue_job_role.name
  policy_arn = aws_iam_policy.glue_job_policy.arn
}

# Cross-account access policy for OrganizationAccountAccessRole with Glue-specific permissions
resource "aws_iam_policy" "org_cross_account_glue_access" {
  provider = aws.dev
  name     = "org-cross-account-glue-s3-logs-access"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "glue:CreateJob",
          "glue:GetJob",
          "glue:GetJobRun",
          "glue:GetJobRuns",
          "glue:StartJobRun",
          "glue:UpdateJob",
          "glue:DeleteJob"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket"
        ]
        Resource = [
          "arn:aws:s3:::${aws_s3_bucket.quackpipe_bucket.id}",
          "arn:aws:s3:::${aws_s3_bucket.quackpipe_bucket.id}/*",
          "arn:aws:s3:::aws-glue-*",
          "arn:aws:s3:::aws-glue-*/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:${var.member_account_id != "" ? var.member_account_id : aws_organizations_account.dev_quackpipe_account.id}:/aws-glue/*"
      },
      {
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = "arn:aws:iam::${var.member_account_id != "" ? var.member_account_id : aws_organizations_account.dev_quackpipe_account.id}:role/role-dev-quackpipe-glue"
      }
    ]
  })
}

# Policy to allow management to work with the new account
resource "aws_iam_policy" "management_dev_access" {
  provider = aws.management
  name     = "management-dev-quackpipe-1-access"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "sts:AssumeRole"
        Resource = "arn:aws:iam::${var.member_account_id != "" ? var.member_account_id : aws_organizations_account.dev_quackpipe_account.id}:role/OrganizationAccountAccessRole"
      },
      {
        Effect = "Allow"
        Action = [
          "glue:CreateJob",
          "glue:GetJob",
          "glue:StartJobRun"
        ]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = "arn:aws:iam::${var.member_account_id != "" ? var.member_account_id : aws_organizations_account.dev_quackpipe_account.id}:role/role-dev-quackpipe-glue"
      }
    ]
  })
}

# Find management's user in management account
data "aws_iam_user" "management" {
  provider  = aws.management
  user_name = "management"
}

# Attach the policy to management
resource "aws_iam_user_policy_attachment" "management_dev_access_attach" {
  provider   = aws.management
  user       = data.aws_iam_user.management.user_name
  policy_arn = aws_iam_policy.management_dev_access.arn
}

# Output the new account ID for reference
output "member_account_id" {
  value       = aws_organizations_account.dev_quackpipe_account.id
  description = "12-digit AWS member account ID created by this configuration"
}

# S3 bucket policy for CloudTrail
resource "aws_s3_bucket_policy" "cloudtrail_bucket_policy" {
  provider = aws.dev
  bucket   = aws_s3_bucket.cloudtrail_bucket.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.cloudtrail_bucket.arn
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.cloudtrail_bucket.arn}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      }
    ]
  })
}