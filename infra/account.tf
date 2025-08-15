# Create the new member account using management provider
resource "aws_organizations_account" "dev_quackpipe_account" {
  provider = aws.management

  # 'name' in Organizations is a display name, not the 12‑digit AWS account ID.
  name = var.account_name
  # Construct email only if domain provided; otherwise a placeholder (Terraform requires it)
  email = var.account_email_domain == "" ? "placeholder+${var.account_name}@example.invalid" : "aws+${var.account_name}@${var.account_email_domain}"

  lifecycle {
    # AWS may normalize email/name; avoid recreation / modification attempts (account:PutAccountName often not permitted)
    ignore_changes = [name, email]
  }
}