terraform {
  required_providers {
    aws = {
        source = "hashicorp/aws"
        version = ">= 5.0"
    }
  }
}
provider "aws" {
  
}
resource "aws_vpc" "main_vpc" {
  cidr_block = "10.0.0.0/16"
  tags = {
    Name = "main_vpc_1"
  }
  enable_dns_support = true
  enable_dns_hostnames = true
}
resource "aws_internet_gateway" "igw" {
  tags = {
    #adding name and adding suffix with vpc id
    Name="igw_for_${aws_vpc.main_vpc.id}"
  }
  vpc_id = aws_vpc.main_vpc.id
}
resource "aws_subnet" "pub_sub1" {
  vpc_id = aws_vpc.main_vpc.id
  tags = {
    Name="pub-sub1-for-${aws_vpc.main_vpc.id}"
  }
  cidr_block = "10.0.0.0/24"
  availability_zone = "ap-south-1a"
  map_public_ip_on_launch = true
}
resource "aws_subnet" "pvt_sub1" {
  vpc_id = aws_vpc.main_vpc.id
  tags = {
    Name = "pvt_sub_for_${aws_vpc.main_vpc.id}"
  }
  cidr_block = "10.0.1.0/24"
  availability_zone = "ap-south-1b"
}
resource "aws_eip" "eip" {
  domain = "vpc"

}
resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.eip.id
  subnet_id = aws_subnet.pub_sub1.id
}
resource "aws_route_table" "pub_rttab" {
  vpc_id = aws_vpc.main_vpc.id
  route  {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
    
  }
}
resource "aws_route_table_association" "tb_ass_for_pub" {
  subnet_id = aws_subnet.pub_sub1.id
  route_table_id = aws_route_table.pub_rttab.id
}
resource "aws_route_table" "pvt_rttab" {
  vpc_id = aws_vpc.main_vpc.id
  route{
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_nat_gateway.nat.id
  }
}
resource "aws_route_table_association" "tb_ass_for_pvt" {
  subnet_id = aws_subnet.pvt_sub1.id
  route_table_id = aws_route_table.pvt_rttab.id
}
resource "aws_security_group" "sg" {
  vpc_id = aws_vpc.main_vpc.id
  name = "sg_for_pub_inst"
  #allowing ssh from everyone
  ingress {
    to_port = 22
    from_port = 22
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    #allow to conect to everywhre in internet as its public instance iam creating
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
resource "aws_instance" "isnt" {
  ami = "ami-00ca570c1b6d79f36"
  instance_type = "t3.micro"
  tags = {
    Name="web-server-with-vpc"
  }
  vpc_security_group_ids = [aws_security_group.sg.id]
  subnet_id = aws_subnet.pub_sub1.id
  
}