# 저장소 구성
resource "aws_ecr_repository" "generator" {
  # 저장소의 이름
  name                 = local.repository_name
  image_tag_mutability = "MUTABLE"
  force_delete         = true    # 저장소 삭제 시 이미지 같이 삭제 여부
  image_scanning_configuration { # 이미지 푸시 시 자동검사
    scan_on_push = true
  }
  tags = {
    Name = "${var.project_name}-ecr-loggen-repo"
  }
}

# ECR 저장에 관련된 생애주기 정책 -> 저장소에 정책 부여
resource "aws_ecr_lifecycle_policy" "generator" {
  repository = aws_ecr_repository.generator.name

  policy = jsonencode({
    rules = [
      {
        # lifecycle 규칙 실행 우선순위
        rulePriority = 1
        # 설명
        description = "최신 이미지 10개만 유지"
        # 선택
        selection = {
          # 태그 존재여부 상관없다. 모든 이미지 대상
          tagStatus = "any"
          # 기준
          countNumber = 10
          # 저장된 이미지 개수가 기준을 초과하면 오래된 이미지를 제외->최신순
          countType = "imageCountMoreThan"
        }
        # 액선
        action = {
          # 오래된 이미지 만료시켜서 삭제
          type = "expire"
        }
      }
    ]
  })
}