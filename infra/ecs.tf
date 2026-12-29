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
  requires_compatibilities = [ "FARGATE" ]

  # 네트워크 구성 : task가 작동할 때 2개의 존을 번갈아 가면서 사용하도록 할당
  # bridge  : Docker 브짓지 네트워크 사용
  # host    : EC2 호스트 네트워크 공유
  # awsvpc  : task마다 독립적인 ENI, private IP, SG 등을 할당 => 고유하게 작동 <- fargate는 이것만 지원
  # none    : 네트워크 사용 x 
  network_mode = "awsvpc"
}