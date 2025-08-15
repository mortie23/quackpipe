# Enable CloudTrail for debugging
resource "aws_cloudtrail" "debug_trail" {
  provider       = aws.dev
  name           = "debug-trail"
  s3_bucket_name = aws_s3_bucket.cloudtrail_bucket.bucket

  include_global_service_events = true
  is_multi_region_trail         = true
  enable_logging                = true

  event_selector {
    read_write_type           = "All"
    include_management_events = true

  }

  depends_on = [aws_s3_bucket_policy.cloudtrail_bucket_policy]
}