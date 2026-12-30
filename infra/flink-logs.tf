# [실버 추가] flink 로그를 cloudwatch에 전송
resource "aws_cloudwatch_log_group" "flink" {
  name              = local.flink_log_group_name
  retention_in_days = var.log_retention_days
}

# 실시간 처리 => 로그 스트림 생성
resource "aws_cloudwatch_log_stream" "flink" {
  name           = local.flink_log_stream_name
  log_group_name = aws_cloudwatch_log_group.flink.name
}