# [실버 추가] AWS Glue Data Catalog, 데이터베이스와 테이블/스키마 제공하는 기능 정의 -> 추후 Athena에서 쿼리(SQL) 사용시 활용됨
# 1. 데이터베이스 구성
resource "aws_glue_catalog_database" "silver" {
  name = "${ lower(replace(var.project_name, "-", "_"))}_silver_glue_db"
}

# 2. 테이블 구성 -> 스키마 완료 -> 기반으로 parquet 형태로 데이터 구성 시 논리적인 테이블 베이스가 됨
#   추후 이 구조를 기반으로 SQL을 수행하여 집계, 통계, 등등 골드 레이어에서 활용할 수 있음
resource "aws_glue_catalog_table" "silver" {
  # 1. 메타 정보
  name              = "silver_logs_tbl"
  database_name     = aws_glue_catalog_database.silver.name
  table_type        = "EXTERNAL_TABLE" # 테이블의 원데이터는 => s3 => 외부에 존재함
  # 2. 파라미터 지정
  parameters        = {
    # 실 데이터가 glue 외부에 있다는 설정
    EXTERNAL              = "TRUE"
    # parquet 압축 형식으로 지정 SNAPPY : 빠른 속도에 초점
    "parquet.compression" = "SNAPPY"
    # 파티션을 활성화 하겠다, 파티션되어서 데이터는 저장 되어 있다
    "projection.enabled"  = "true"

    # 파티션 정보 year, month, day, hour => 타입, 값 범위 지정
    "projection.year.type"  = "integer"
    "projection.year.range" = "2026,2040"

    "projection.month.type"   = "integer"
    "projection.month.range"  = "1,12"
    "projection.month.digits" = "2"

    "projection.day.type"   = "integer"
    "projection.day.range"  = "1,31"
    "projection.day.digits" = "2"

    "projection.hour.type"   = "integer"
    "projection.hour.range"  = "0,23"
    "projection.hour.digits" = "2"

    # 파티션 s3 경로 규칙 => ${year}를 통째로 전달하기 위해서 $를 다시 붙임 $${year}
    "storage.location.template" = "s3://${aws_s3_bucket.data.bucket}/silver/year=$${year}/month=$${month}/day=$${day}/hour=$${hour}"
  }
  # 3. 실제 데이터의 위치, 형식, 스키마 등등 정보 세팅
  storage_descriptor {}
  # 4. 키 설정 (파티션의로 데이터가 배치 => year, month, day, hour => 열검색 사용 적절 구성)
  partition_keys {}
  partition_keys {}
  partition_keys {}
  partition_keys {}
}