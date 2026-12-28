# 목표
- 다양한 도메인에 대한 실제적인 로그 생성기
- Fargate + ECR + ECS를 이용하여 로그 발생 (서버리스)
- 스크립트를 통해서 구동/중지/옵션부여등
- 인프라 구성은 테라폼 진행
- 로그는 Cloudwatch에 기록 -> s3등 확장(다른 브런치)
- 실제 => 클라이언트/공장등 -> 서비스 -> 로그 -> 수집
- `log_gen(시뮬레이터)` > bronze 단계 구성 (kinesis,firehose,s3) > silver 단계 구성 (pandas/spark등 활용, s3, flink/lambda) > gold 단계 구성 (athena, opensearch)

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