# [실버 추가] flink 리소스 구성
locals {
  # flink 앱 로컬 경로
  # "${path.module} : ~/infra
  flink_artifact_path = "${path.module}/../flink/target/flink-silver.zip"
  # zip 내용에 MD5 해시 계산 -> 코드가 변경되었는지 식별 용도 활용
  flink_artifact_hash = filemd5(local.flink_artifact_path)

  # flink 관련
  flink_application_name = "${var.project_name}-silver-flink"
}

# flink app -> s3에 위치
# 리소스 생성 => s3내에 객체 생성 => 파일 업로드 진행됨
resource "aws_s3_object" "flink_app" {
  bucket = aws_s3_bucket.data.id
  # 키 이름에 해시를 부여 => 해시 변경(코드 수정/재압축 등) => 재업로드 진행 => 최신코드 지정
  key = "flink/applications/flink-silver-${local.flink_artifact_hash}.zip"
  # 로컬 경로
  source = local.flink_artifact_path
  # zip 파일에 대한 해시 검사 > 소스 변화 감지
  source_hash = local.flink_artifact_hash
  # 의존성
  depends_on = [ aws_s3_bucket_public_access_block.data ]
}

# flink
resource "aws_kinesisanalyticsv2_application" "silver" {
  # 이름 
  name = local.flink_application_name
  # 설명
  description = "silver kinesis using flink"
  # 런타임 환경
  runtime_environment = var.flink_runtime_environment
  # 앱 실행 여부 : true 인프라 구성 시 즉시 시행, false 직접 실행하여 처리(생성만 함)
  start_application = var.flink_start_application
}