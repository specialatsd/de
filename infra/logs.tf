# 로그를 cloudwatch에 저장 => 로그 그룹 필요

resource "aws_cloudwatch_log_group" "generator" {
  name              = local.log_group_name
  # 로그 보관 기간 -> 이후가 되면 자동 삭제
  retention_in_days = var.log_retention_days
  tags = {
    Name = "${local.cluster_name}-cluster-log"
  }
}