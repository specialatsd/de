locals {
  # 해당 리전에서 사용한 az를 구한 후
  # 앞에서부터 사용가능한 az를 선택함
  # 개수는 변수에서 설정
  availability_zones = slice(
    data.aws_availability_zones.available.names, # 사용가능한 az 목록
    0,
    length(var.public_subnet_cidrs)
  )

  # 필요한 이름 설정
  # ECR 클러스터명
  cluster_name = "${var.project_name}-cluster"
  # Fargate 작업 시 task 명
  task_family = "${var.project_name}-task"
  # ECR 저장소 명
  repository_name = "${var.project_name}-repo"
  # Cloudwatch의 로그 그룹
  log_group_name = "/ecs/${var.project_name}"

  # [브론즈 추가] kinesis 이름
  kinesis_stream_name = "${var.project_name}-kinesis"
  firehose_name       = "${var.project_name}-firehose"
}

# [실버 추가]
locals {
  silver_kinesis_stream_name = "${var.project_name}-silver-kinesis"
  silver_firehose_name       = "${var.project_name}-silver-firehose"
}

locals {
  rejected_kinesis_stream_name = "${var.project_name}-rejected-kinesis"
  rejected_firehose_name       = "${var.project_name}-rejected-firehose"
}