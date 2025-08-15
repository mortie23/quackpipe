# Get the default VPC
data "aws_vpc" "default" {
  provider = aws.dev
  default  = true
}

# Get default subnet
data "aws_subnet" "default" {
  provider          = aws.dev
  vpc_id            = data.aws_vpc.default.id
  availability_zone = data.aws_availability_zones.available.names[0]
}

# Get available AZs
data "aws_availability_zones" "available" {
  provider = aws.dev
  state    = "available"
}

# Security group for the EC2 instance with SSH access
resource "aws_security_group" "glue_activation_sg" {
  provider    = aws.dev
  name        = "glue-activation-sg"
  description = "Security group for EC2 with SSH access"
  vpc_id      = data.aws_vpc.default.id

  # SSH access from your public IP
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${var.my_public_ip}/32"]
    description = "SSH access from authorized IP"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Environment = "dev"
    Project     = "quackpipe"
    Purpose     = "glue-activation"
  }
}

# Key pair for SSH access
resource "aws_key_pair" "glue_activation_key" {
  provider   = aws.dev
  key_name   = "glue-activation-key"
  public_key = var.ssh_public_key

  tags = {
    Environment = "dev"
    Project     = "quackpipe"
    Purpose     = "glue-activation"
  }
}