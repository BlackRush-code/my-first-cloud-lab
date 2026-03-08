# 1. Настройка подключения к нашему локальному облаку (LocalStack)
provider "aws" {
  region                      = "us-east-1"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  s3_use_path_style           = true

  endpoints {
    s3  = "http://localhost:4566"
    ec2 = "http://localhost:4566"
    sts = "http://localhost:4566"
  }
}

# 2. Создаем виртуальную сеть (VPC)
resource "aws_vpc" "main_network" {
  cidr_block = "10.0.0.0/16"
  tags = {
    Name = "MyFullCloudNetwork"
  }
}

# 3. Создаем комнату внутри сети (Subnet)
resource "aws_subnet" "main_subnet" {
  vpc_id     = aws_vpc.main_network.id
  cidr_block = "10.0.1.0/24"
  tags = {
    Name = "Subnet-For-Apps"
  }
}

# 4. Создаем "Стены" — Группа безопасности (Security Group)
# Без этого блока на сервер нельзя будет зайти
resource "aws_security_group" "allow_web_and_ssh" {
  name        = "allow_web_and_ssh"
  description = "Allow SSH and HTTP traffic"
  vpc_id      = aws_vpc.main_network.id

  # Разрешаем SSH (для управления сервером)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Разрешаем HTTP (чтобы работал сайт)
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Разрешаем серверу самому выходить в интернет
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# 5. Создаем сам сервер (EC2 Instance)
resource "aws_instance" "my_server" {
  ami           = "ami-005e54dee72cc1d00" 
  instance_type = "t2.micro"
  subnet_id     = aws_subnet.main_subnet.id
  
  # Привязываем сервер к созданной группе безопасности
  vpc_security_group_ids = [aws_security_group.allow_web_and_ssh.id]

  tags = {
    Name = "MyMainServer"
  }
}

# 6. Создаем облачное хранилище (S3 Bucket)
resource "aws_s3_bucket" "my_storage" {
  bucket = "black-learning-bucket-2026"
}

# --- ВЫВОДЫ (То, что Tofu напишет в конце) ---

output "server_private_ip" {
  value = aws_instance.my_server.private_ip
}

output "storage_name" {
  value = aws_s3_bucket.my_storage.bucket
}