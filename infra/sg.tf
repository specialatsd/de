# ecs => cloudwatch or s3, kinesis, ... 내부 서비스로만 전개, 외부 연결 x
resource "aws_security_group" "fargate" {
  name        = "${var.project_name}-fargate-sg"
  description = "fargate only"
  vpc_id      = aws_vpc.main.id
  tags = {
    Name = "${var.project_name}-fargate-sg"
  }
  # ingress x => 모두 차단
}

# egress 별도 구성 (새로운 유형)
resource "aws_vpc_security_group_egress_rule" "fargate" {
  security_group_id = aws_security_group.fargate.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # 모든 프로토콜
}