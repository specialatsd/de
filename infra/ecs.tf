# 컨테이너의 실행환경 제공
# 1. 클러스터 생성 (기본 옵션으로 진행)
resource "aws_ecs_cluster" "generator" {
  name = local.cluster_name
}

# 2. Fargate에서 실행할(Fargate 실행환경) 로그 생성기 컨테이너에 대한 실행 명세서 구성

resource "aws_ecs_task_definition" "generator" {
  # task 여러번 진행, 수정 발생될 수 있음 -> 이름:1, 이름:2, 이름:3, .... 관리 -> family
  family = local.task_family

  # fargate 사용 : task가 어떻게 정의된 환경(인프라)에서 사용할 것인지 지정
  requires_compatibilities = ["FARGATE"]

  # 네트워크 구성 : task가 작동할 때 2개의 존을 번갈아 가면서 사용하도록 할당
  # bridge  : Docker 브짓지 네트워크 사용
  # host    : EC2 호스트 네트워크 공유
  # awsvpc  : task마다 독립적인 ENI, private IP, SG 등을 할당 => 고유하게 작동 <- fargate는 이것만 지원
  # none    : 네트워크 사용 x 
  network_mode = "awsvpc"

  # 컴퓨팅 용량 지정
  cpu    = tostring(var.task_cpu)
  memory = tostring(var.task_momory)
  # 서버리스, 컴퓨터 자원 설정 -> 임대
  runtime_platform {
    operating_system_family = "LINUX"  # 컨테이너 실행 환경에 대한 os
    cpu_architecture        = "X86_64" # 아키텍쳐
  }

  # 권한(ecs 기본, ecr push, cloudwatch 로그기록)
  execution_role_arn = aws_iam_role.ecs_role.arn
  # [브론즈 추가] 컨테이너 내부에서 파이썬 가동(로그젠)되어 로그 생성하여 kinesis 전송하는 권한
  task_role_arn = aws_iam_role.ecs_task_kinesis.arn

  # 컨테이너 상세 정의서(명세서)
  container_definitions = jsonencode([
    {
      # 컨테이너 이름
      name = "log-generator"
      # 이미지 명
      image = "${aws_ecr_repository.generator.repository_url}:${var.image_tag}"
      # 본 컨테이너는 해당 task의 필수 컨테이너다 선언.
      essential = true

      # 환경변수 -> 외부에서 통제 가능함
      environment = [
        # [브론즈 추가]
        # kinesis 기능 활성화
        { name = "KINESIS_ENABLED", value = "true" },
        # kinesis 이름
        { name = "KINESIS_STREAM_NAME", value = aws_kinesis_stream.logs.name },
        { name = "DOMAIN", value = "ecommerce" },
        { name = "DURATION_SECONDS", value = "300" },
        { name = "MAX_EVENTS", value = "0" },
        { name = "BASE_RPS", value = "2.0" },
        { name = "TIME_SCALE", value = "1.0" },
        { name = "CORRUPTION_RATE", value = "0.03" },
        { name = "INCLUDE_CORRUPTION_LABEL", value = "false" },
        { name = "OUTPUT_MODE", value = "stdout" },
        { name = "LOG_FILE", value = "/tmp/generated-logs.jsonl" },
        { name = "TIMEZONE", value = "Asia/Seoul" },
        { name = "FAKER_LOCALE", value = "ko_KR" },
        { name = "ENVIRONMENT", value = "simulation" },
        { name = "RUN_ID", value = "manual" }
      ]

      # cloudwatch 로그 전송 설정
      logConfiguration = {
        # cloudwatch용 드라이버
        logDriver = "awslogs"

        options = {
          # 로그가 전달되는 그룹 및 리전
          "awslogs-group"  = aws_cloudwatch_log_group.generator.name
          "awslogs-region" = var.aws_region
          # 프리픽스 설정
          "awslogs-stream-prefix" = "generator"
        }
      }
    }
  ])
}