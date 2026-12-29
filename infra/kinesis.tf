# [브론즈 추가] 로그데이터를 직접 받아서 스트리밍 처리(샤드(전용회선)설정)하여 firehose로 전달
# Kinesis Data Stream : KDS
# 온디맨드 : 데이터 트레픽양 예측 못함 => 자동 샤드 수를 조정
# [v]프로비저닝 : 데이터 트레픽양 예측하여서 샤드 수 고정

resource "aws_kinesis_stream" "logs" {
  name = local.kinesis_stream_name
}