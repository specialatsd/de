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