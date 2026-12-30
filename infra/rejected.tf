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

# 실버레이어 단계에서 비정상 데이터가 흘러가는 kinesis에 연동되는 firehose 구성
resource "aws_kinesis_firehose_delivery_stream" "rejected" {
  destination = "extended_s3"

  name = local.rejected_firehose_name

  kinesis_source_configuration {
    kinesis_stream_arn = aws_kinesis_stream.rejected.arn
    role_arn           = aws_iam_role.rejected_firehose_role.arn
  }

  extended_s3_configuration {
    bucket_arn          = aws_s3_bucket.data.arn
    role_arn            = aws_iam_role.rejected_firehose_role.arn
    buffering_size      = var.firhose_buffer_size
    buffering_interval  = var.firhose_buffer_interval
    compression_format  = "GZIP"
    custom_time_zone    = "Asia/Seoul"
    prefix              = "rejected/year=!{timestamp:yyyy}/month=!{timestamp:MM}/day=!{timestamp:dd}/hour=!{timestamp:HH}/"
    error_output_prefix = "error/rejected/!{firehose:error-output-type}/year=!{timestamp:yyyy}/month=!{timestamp:MM}/day=!{timestamp:dd}/hour=!{timestamp:HH}/"
  }
  depends_on = [
    aws_iam_role_policy.firehose_rejected
  ]
}