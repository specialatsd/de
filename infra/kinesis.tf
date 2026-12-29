# [브론즈 추가] 로그데이터를 직접 받아서 스트리밍 처리(샤드(전용회선)설정)하여 firehose로 전달
# Kinesis Data Stream : KDS
# 온디맨드 : 데이터 트레픽양 예측 못함 => 자동 샤드 수를 조정
# [v]프로비저닝 : 데이터 트레픽양 예측하여서 샤드 수 고정

resource "aws_kinesis_stream" "logs" {
  name = local.kinesis_stream_name
  # 구성방식
  stream_mode_details {
    # 프로비저닝 모드로 구성 => 샤드 수 직접 지정
    stream_mode = "PROVISIONED"
  }
  # 샤드 수 설정
  shard_count = var.kineses_shard_count
  # kinesis -> firehose로 전송하는 데이터가 전송 안되었다면 언제까지 보관할 것인가?
  retention_period = var.kinesis_retention_hour
}