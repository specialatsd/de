# 목표
- 다양한 도메인에 대한 실제적인 로그 생성기
- Fargate + ECR + ECS를 이용하여 로그 발생 (서버리스)
- 스크립트를 통해서 구동/중지/옵션부여등
- 인프라 구성은 테라폼 진행
- 로그는 Cloudwatch에 기록 -> s3등 확장(다른 브런치)
- 실제 => 클라이언트/공장등 -> 서비스 -> 로그 -> 수집
- `log_gen(시뮬레이터)` > bronze 단계 구성 (kinesis,firehose,s3) > silver 단계 구성 (pandas/spark등 활용, s3, flink/lambda) > gold 단계 구성 (athena, opensearch)
- log_gen 브런치 목표 인프라
  ```
  로그발생 -> ecs에서 task 가동 -> aws ecs run-task ...
  
                                    ┌→ CloudWatch Logs
                                    │   운영/디버깅
    `Fargate 기반 log generator` ────┤
  ```

# AWS Fargate
- ECS, EKS 내부에서 실행 환경에 대한 선택 옵션
- 관리 콘솔이 AWS에서는 없음
- 특징
    - EC2와 같이 직접 구성 하는 서비스 x
    - 이미지 생성 => ECR 등록 => 필요시 ECS를 이용하여 컨테이너 직접 실행 -> `서버리스` 방식으로 실행
    - 비용 가장 저렴
    - 구성 => 테라폼 구성 (인프라 구성)

# 로그 생성기
## 로그 포멧
```json
{
  "schema_version": "1.0",
  "record_type": "application_log",
  "event_id": "...",
  "trace_id": "...",
  "run_id": "...",
  "occurred_at": "2026-08-12T16:30:11.123+09:00",
  "generated_at_utc": "2026-08-12T07:30:11.123+00:00",
  "domain": "ecommerce",
  "event_type": "order_created",
  "service": {...},
  "client": {...},
  "request": {
    "method": "POST",
    "path": "/api/orders",
    "request_bytes": 1234
  },
  "response": {
    "status_code": 201,
    "latency_ms": 287,
    "response_bytes": 3590
  },
  "data": {... domain specific ...}  <- 도메인별로 커스텀 구성
}
```

## 도메인별 이벤트
| DOMAIN | 주요 이벤트 예시 |
|---|---|
| `ecommerce` | product_view, search, add_to_cart, checkout, order_created, payment_completed |
| `finance` | account_login, balance_inquiry, card_payment, transfer, deposit, withdrawal |
| `smartfactory` | sensor_reading, equipment_state, quality_inspection, alarm, maintenance_event |
| `game` | login, session_heartbeat, match_started, match_finished, item_purchase, quest_completed |

## 로그 발생
- 고려 사항
    - 실제 샘플 데이터, 발생 빈도등 상황 사전에 인지 하면 유리(실제적 데이터 구성)
    - 시간대별 가중치
    - 평일/주말 가중치
    - 간혈적 부스터 발생(트레픽 상승)
- 예
    - 이커머스 : 점심/저녁 시간대 트레픽 증가, 주말 감소
    - 금융 : 평일 주간 시간 증가, 주말 감소
    - 팩토리 : 24시간 일정, 
    - 게임 : 저녁/야간 피크, 주말 증가세
    - 이른 트레픽은 2배 3배등 설정하여 가중 처리 필요

## 오염 데이터
- 비율 지정=> 3% 비율로 생산등 구성 가능
- 오염 유형
```
missing_field
null_required
wrong_type
invalid_timestamp
numeric_outlier
invalid_enum
negative_latency
duplicate
malformed_json
...
```

# 로그 발생기 + 데이터파이프라인 연결
```
```
              Data Source Simulator
              Fargate + Python/Faker /  E`L`K, E`F`K
                      │ <- (다양한 출력 방향으로 전개)
    ┌─────────────────┼─────────────────┐
    │                 │                 │
    ▼                 ▼                 ▼
    S3              Kinesis            Kafka
File/Batch         AWS Stream       Event Stream
    │                 │                 │
    └─────────────┬───┴─────────────────┘
                  ▼
            Bronze Layer (law 데이터 적제, s3 저장)
                  │
          ETL / ELT Processing
      Pandas / Polars / Spark   <- Ai에게 요청해서 구성, 챕터 4에서 진행
                  │
                Silver
                  │
                Gold
                  │
    Athena / OpenSearch / BI   <- 데이터를 필요로 하는 고객에게 전달
```
- 간략
```
Fargate(python+ecs등) -> Kinesis -> firehose -> S3(Bronze Layer)
```

# 스크립트
- run-local.bat|sh
    - 로컬 PC에서 로그 생성
```
# 구동
# cmd
.\scripts/run-local.bat [domain] [duration] [rps] [corruption] [output] [time_scale]
./scripts/run-local.sh [domain] [duration] [rps] [corruption] [output] [time_scale]
```

# 샘플 (금융, 60초 동안 발생, 초당 5건 발생, 오염데이터 2% 발생, 출력은 both, 스케일 1)
.\scripts\run-local.bat finance 60 5 0.02 both 1
```
- setup.bat|sh
    - run-generatort.bat|sh 위해서 사전 세팅
        - Docker 기분 구동 후 진행
        - 인프라 구성(테라폼), 이미지(로그제너레이터 포함) 도커로 생성 > 푸시
    - 처리 순서
        - terraform init
        - terraform init
            - ECR 저장소 생성
            - ECS/Fargate 구동을 위한 세부 인프라 구성
        - ECR 로그인
        - Docker를 이용하여 Build
        - ECR 이미지 Push

- run-generatort.bat|sh
    - fargate로 로그 생성 내용

# 로그 제너레이터 구조
```
/
L generator
    L app                   # 실제 제너레이터 구성 코드
        L domains
            L __init__.py
            L ecommerce.py      # 이커머스 도메인 제네레이터
            L finance.py        # 금융 도메인 제네레이터
            L game.py           # 게임 도메인 제네레이터
            L smartfactory.py   # 스마트팩토리 도메인 제네레이터
        L __init__.py
        L main.py           # 전체 실행, 제어 담당, 엔트리 포인트
        L config.py         # 환경변수, 설정 등 관리 담당
        L common.py         # 공통 로그 필드 생성
        L corruption.py     # 오염 데이터 생성
        L traffic.py        # 데이터 발생 속도 제어
        L output.py         # 데이터 출력 및 전송  -> 파이프 연결
    L Dockerfile            # 이미지 구성을 위한 도커파일
    L requirements          # 설치 패키지
```

# 인프라 구성
- [*]variable.tf   : 리전, 프로젝트명, ...
- [v]version.tf    : 버전
- [v]provider.tf   : 공급자 (aws)
- [v]locals.tf     : 반복 데이터, 가공값,
- [v]vpc.tf        : 네트워크 (publice subnet 계열만 필요)
- [v]sg.tf         : 보안그룹 
- [v]iam.tf        : fargate가 ecr에서 이미지 획득, cloudwatch에 로그 기록 -> 권한 부여
- [v]logs.tf       : cloudwatch에 로그 그룹을 생성하여 저장(추후 데이터 파이프라인 구성시 제외) -> 모니터링
- [v]ecr.tf        : 로그 생성기를 가진 이미지(도커로 생성) 저장하는 저장소
- [v]ecs.tf        : 클러스터를 구성 이미지 가져와서 컨테이너가 구동되는 실행환경(fargate) 제공 -> 1회성(서버리스, 상시운영 x -> 비용 저렴)
- [v]output.tf     : 각종 정보 출력

# 세팅
- 조건
    - 로컬 pc에서 .\scripts/run-local.bat 구동 테스트 OK
    - 인프라 구성 plan OK
- 세팅 (프로젝트 루트에서 진행)
    ```
    .\scripts/run-local.bat
    ./scripts/run-local.sh
    ```
  - terraform init
  - terraform apply
    - ecr repository 생성
    - ecs/fargate 관련 인프라 구성 
  - ECR 로그인
  - Docker를 이용하여 이미지 Build
  - ECR에 태그 latest인 이미지를 push


# 로그 발생
    ```
    .\scripts/run-generator.bat [domain] [duration] [rps] [corruption] [task_count] [region] [time_scale]
    ./scripts/run-generator.sh [domain] [duration] [rps] [corruption] [task_count] [region] [time_scale]
    ```
- 샘플
```
.\scripts/run-generator.bat ecommerce 10 5 0.01 1 ap-northeast-2 1
```

# 삭제 (위치에 따라 명령 옵션 조절)
```
# ~/infra에서 아래 명령
terraform destroy
```