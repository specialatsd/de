# [실버 추가] 리젝 데이터 처리 레이어 구성을 위한 kinesis, firehose 통합 구성
resource "aws_kinesis_stream" "rejected" {
  name = local.rejected_kinesis_stream_name
  # 구성방식
  stream_mode_details {
    # 프로비저닝 모드로 구성 => 샤드 수 직접 지정
    stream_mode = "PROVISIONED"
  }
  # 샤드 수 설정
  shard_count = var.rejected_kineses_shard_count
  # kinesis -> firehose로 전송하는 데이터가 전송 안되었다면 언제까지 보관할 것인가?
  retention_period = var.rejected_kinesis_retention_hour
}