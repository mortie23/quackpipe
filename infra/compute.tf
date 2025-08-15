# Get latest Amazon Linux 2 AMI
data "aws_ami" "amazon_linux" {
  provider    = aws.dev
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

# EC2 instance for Glue activation with SSH access
resource "aws_instance" "glue_activation_instance" {
  provider               = aws.dev
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = "t2.nano" # Smallest available instance type
  subnet_id              = data.aws_subnet.default.id
  vpc_security_group_ids = [aws_security_group.glue_activation_sg.id]
  key_name               = aws_key_pair.glue_activation_key.key_name

  # Basic setup without auto-shutdown
  user_data = <<-EOF
    #!/bin/bash
    echo "Instance started for service activation and SSH access"
    echo "Instance ready for SSH access"
  EOF

  tags = {
    Environment = "dev"
    Project     = "quackpipe"
    Purpose     = "glue-activation"
    Name        = "glue-activation-instance"
  }

  depends_on = [aws_organizations_account.dev_quackpipe_account]
}