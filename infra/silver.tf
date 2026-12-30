# [실버 추가] 실버 레이어 구성을 위한 kinesis, firehose 통합 구성
resource "aws_kinesis_stream" "silver" {
  name = local.silver_kinesis_stream_name
  # 구성방식
  stream_mode_details {
    # 프로비저닝 모드로 구성 => 샤드 수 직접 지정
    stream_mode = "PROVISIONED"
  }
  # 샤드 수 설정
  shard_count = var.silver_kineses_shard_count
  # kinesis -> firehose로 전송하는 데이터가 전송 안되었다면 언제까지 보관할 것인가?
  retention_period = var.silver_kinesis_retention_hour
}

# 실버레이어 단계에서 정상 데이터가 흘러가는 kinesis에 연동되는 firehose 구성
resource "aws_kinesis_firehose_delivery_stream" "silver" {
  destination = "extended_s3"

  name = local.silver_firehose_name

  kinesis_source_configuration {
    kinesis_stream_arn = aws_kinesis_stream.silver.arn
    role_arn = aws_iam_role.silver_firehose_role.arn
  }

  extended_s3_configuration {
    bucket_arn          = aws_s3_bucket.data.arn
    role_arn            = aws_iam_role.silver_firehose_role.arn
    buffering_size      = var.firhose_buffer_size
    buffering_interval  = var.firhose_buffer_interval
    # parquet 형식, 압축 Snappy => glue 연동 되어서 처리
    compression_format  = "UNCOMPRESSED" # 원본
    # glue 관련
    data_format_conversion_configuration {
      # 1. 데이터 형식 변환 기능 활성화 세팅
      enabled = true
      # 2. 입력 데이터 형식 설정
      input_format_configuration {}
      # 3. json을 parquet로 변환할 때 참조할 스키마 설정
      schema_configuration {
        database_name   = aws_glue_catalog_database.silver.name 
        table_name      = aws_glue_catalog_table.silver.name
        # firehose에서 glue data catalog에 접근하기 위한 iam role
        role_arn        = aws_iam_role.silver_firehose_role.arn
        region          = var.aws_region
        # 해당 테이블의 최신 스키마 버전으로 사용
        version_id      = "LATEST"
      }
      # 4. 출력 데이터 형식 설정
      output_format_configuration {}
    }
    custom_time_zone    = "Asia/Seoul"
    prefix              = "silver/year=!{timestamp:yyyy}/month=!{timestamp:MM}/day=!{timestamp:dd}/hour=!{timestamp:HH}/"
    error_output_prefix = "error/silver/!{firehose:error-output-type}/year=!{timestamp:yyyy}/month=!{timestamp:MM}/day=!{timestamp:dd}/hour=!{timestamp:HH}/"
  }
  depends_on = [
    aws_iam_role_policy.firehose_silver
  ]
}