# [브론즈 추가] 데이터 레이크 역할, 브론즈, 실버, 골드 데이터를 저장하는 스토리지
resource "aws_s3_bucket" "data" {
  # 버킷명 (하위 경로로 브론즈, 실버, 골드 데이터 관리)
  bucket = "${var.project_name}-s3-bk-${data.aws_caller_identity.current.account_id}"
  # 버킷 삭제 시 내부 데이터도 같이 삭제 되게 할 것인가?
  # 현재 실습 true, 프로젝트 구성 시 false => 상황에 맞게 조절
  force_destroy = true
}
# 외부 public 접근 차단 (내부에서만 접근 가능, 권한이 있는 경우에만 접근)
resource "aws_s3_bucket_public_access_block" "data" {
  # 버킷
  bucket = aws_s3_bucket.data.id
  # 정책
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}