# [브론즈 추가] kinesis로부터 전달된 데이터를 모아서(버퍼링, 시간|용량 기준) s3로 전송 -> 지연시간 발생함

resource "aws_kinesis_firehose_delivery_stream" "logs" {
  # 대상 유형
  destination = "extended_s3"
  
  # 이름
  name = local.firehose_name

  # 입력 상세
  kinesis_source_configuration {
    # 리소스 지정
    kinesis_stream_arn = aws_kinesis_stream.logs.arn
    # 해당 리소스의 읽기 권한을 가진 role 지정
    role_arn = aws_iam_role.firehose_role.arn
  }

  # 출력(대상) 상세
  extended_s3_configuration {
    # 버킷
    bucket_arn = aws_s3_bucket.data.arn
    # 역할
    role_arn = aws_iam_role.firehose_role.arn
    # 버퍼링 용량, 시간 설정
    buffering_size      = var.firhose_buffer_size
    buffering_interval  = var.firhose_buffer_interval
  }
  # 의존성
  depends_on = [ 
    # 선행적으로 해당 정책이 먼저 구성되어야 함
    aws_iam_role_policy.firehose
   ]
}