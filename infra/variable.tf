variable "aws_region" {
  default     = "ap-northeast-2"
  description = "AWS내 구성된 인프라의 리전"
  type        = string
}

variable "project_name" {
  default     = "ai-cp2-06-loggen"
  description = "리소스에 적용한 프로젝트명"
  type        = string
}

variable "vpc_cidr" {
  default     = "10.20.0.0/16"
  description = "VPC CIDR, fargate 전용"
  type        = string
}

variable "public_subnet_cidrs" {
  # 대부분 리전은 AZ가 최소 2개 ~ 4개
  default     = ["10.20.1.0/24", "10.20.2.0/24"]
  description = "AZ 가용영역 2개로 지정"
  type        = list(string)
}

variable "log_retention_days" {
  default     = 7
  description = "로그 저장 기간. 이후 자동 삭제"
  type        = number
}