# 저장소 구성
resource "aws_ecr_repository" "generator" {
  # 저장소의 이름
  name = "${local.repository_name}"
  image_tag_mutability = "MUTABLE"
  force_delete = true # 저장소 삭제 시 이미지 같이 삭제 여부
  image_scanning_configuration { # 이미지 푸시 시 자동검사
    scan_on_push = true
  }
  tags = {
    Name = "${var.project_name}-ecr-loggen-repo"
  }
}
