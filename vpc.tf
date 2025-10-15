resource "aws_vpc" "this" {
  cidr_block = var.vpc_cidr
  tags       = { Name = "ecs-alb-vpc" }
}


resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.this.id
  tags   = { Name = "ecs-alb-igw" }
}


data "aws_availability_zones" "available" {}

resource "aws_subnet" "public" {
  for_each = zipmap(
    slice(data.aws_availability_zones.available.names, 0, length(var.public_subnet_cidrs)),
    var.public_subnet_cidrs
  )

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value
  availability_zone       = each.key
  map_public_ip_on_launch = true

  tags = { Name = "ecs-public-${each.key}" }
}

resource "aws_subnet" "private" {
  for_each = zipmap(
    slice(data.aws_availability_zones.available.names, 0, length(var.private_subnet_cidrs)),
    var.private_subnet_cidrs
  )

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value
  availability_zone       = each.key
  map_public_ip_on_launch = false

  tags = { Name = "ecs-private-${each.key}" }
}



resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = { Name = "ecs-public-rt" }
}


resource "aws_route_table_association" "public_assoc" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}