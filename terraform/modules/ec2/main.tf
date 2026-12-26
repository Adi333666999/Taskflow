resource "aws_instance" "app" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.public_subnet_id
  vpc_security_group_ids      = [var.ec2_sg_id]
  associate_public_ip_address = true

  user_data = base64encode(<<-EOF
    #!/bin/bash
    apt-get update -y
    apt-get install -y docker.io
    systemctl start docker
    systemctl enable docker
    docker run -d --name taskflow --restart always \
      -p 80:5000 \
      -p 5000:5000 \
      -e DATABASE_URL="${var.database_url}" \
      ${var.docker_image}
  EOF
  )

  tags = {
    Name = "${var.project_name}-ec2"
  }
}
