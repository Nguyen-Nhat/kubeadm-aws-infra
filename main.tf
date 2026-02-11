resource "aws_key_pair" "k8s" {
  key_name   = var.key_name
  public_key = file(var.public_key_path)
}

resource "aws_security_group" "k8s_cluster" {
  name        = "k8s-cluster-sg"
  description = "Security group for Kubernetes cluster"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "K8s API Server"
    from_port   = 6443
    to_port     = 6443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "All traffic within the VPC"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["172.31.0.0/16"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "master" {
  ami           = "ami-08d59269edddde222"
  instance_type = var.instance_type
  key_name      = aws_key_pair.k8s.key_name
  user_data = file("${path.module}/bootstrap/master.sh")
  vpc_security_group_ids = [aws_security_group.k8s_cluster.id]
  tags = {
    Name = "k8s-master"
  }
}

resource "aws_eip" "master_eip" {
  instance = aws_instance.master.id
  domain = "vpc"
  tags = {
    Name = "k8s-master-eip"
  }
}


resource "aws_instance" "worker" {
  count = var.worker_number
  ami           = "ami-08d59269edddde222"
  instance_type = var.instance_type
  key_name      = aws_key_pair.k8s.key_name
  user_data = file("${path.module}/bootstrap/worker.sh")
  vpc_security_group_ids = [aws_security_group.k8s_cluster.id]
  depends_on = [
    aws_instance.master
  ]
  tags = {
    Name = "k8s-worker-${count.index + 1}"
  }
}

resource "aws_ec2_instance_state" "state_master" {
  instance_id = aws_instance.master.id
  state = var.cluster_state
}

resource "aws_ec2_instance_state" "state_worker" {
  count = var.worker_number
  instance_id = aws_instance.worker[count.index].id
  state = var.cluster_state
}
resource "local_file" "node_ips" {
  filename = "ip.txt"
  content = <<EOF
Master Elastic IP:  ${aws_eip.master_eip.public_ip}
Worker Public IPs:  ${join(", ", aws_instance.worker[*].public_ip)}
EOF
}

