resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags = {
    Name = "${var.project_name}-vpc"
  }
}

resource "aws_internet_gateway" "public" {
  tags = {
    Name = "${var.project_name}-igw"
  }
  vpc_id = aws_vpc.main.id
}

resource "aws_subnet" "public" {
  vpc_id            = aws_vpc.main.id
  count             = length(var.public_subnet_cidrs)
  availability_zone = local.availability_zones[count.index]
  cidr_block        = var.public_subnet_cidrs[count.index]

  map_public_ip_on_launch = true # public
  tags = {
    Name = "${var.project_name}-public-${count.index + 1}"
    # 커스텀 태그 표시 -> 쿠버네티스 식별
    "kubernetes.io/role/alb" = "1"
  }
}

resource "aws_route_table" "public" {
  tags = {
    Name = "${var.project_name}-public-rt"
  }
  vpc_id = aws_vpc.main.id
  # 어디서 들어오던 트레픽을 IGW에 전달
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.public.id
  }
}

resource "aws_route_table_association" "public" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}