# 목표
- 데이터 엔지니어 업무를 위한 데이터 파이프라인 관련 프로젝트
    - Airflow 기본 구성 습득
    - 사용법 습득

# 세팅
- 도커파일, 패키지문서, 도커 컴포즈 파일 위치
- 컨테이너 생성
```
# 생성
docker compose up -d --build

# 삭제
docker compose down
```
- 대시보드 접속
```
http://localhost:8080
```
- ID : admin
- 비번 확인
```
    docker compose exec airflow cat /opt/airflow/simple_auth_manager_passwords.json.generated
```

- 로컬 PC(호스트 PC, 개발 PC)
```
    pip install apache-airflow-providers-amazon boto3>=1.35
```

# 버전별 특징
- Task 구성법
    - airflow 1.x : 
        - task 구성은 `오퍼레이터` 중심 => task 생성
    - airflow 2.x : 
        - `task flow` 중심으로 오퍼레이터 구성 @task 등장, 하이브리드(@task, operator) => task 생성
    - airflow 3.x : 
        - task flow `sdk` 중심으로 API 개편, 진입로 일원화 됨, 하이브리드(@task, operator) => task 생성


# AWS 연동
- airflow 대시보드 > 홈 > 관리자 > 커넥션 추가 > 
    ![alt text](image.png)
- 추가 필드 
```
    "region_name": "ap-northeast-2"
```

# S3
- 데이터 레이크
    - 다양한 데이터를 원본(원본에 가까운) 상태로 대규모 저장, 필요시 가공/분석 등 할 수 있는 데이터 저장소
- 어디서든 원하는 양의 데이터를 저장 및 검색
- Amazon S3는 업계 최고의 확장성, 데이터 가용성, 보안 및 성능을 제공하는 객체 스토리지 서비스입니다.
- s3의 모든 객체는 `버킷`에 저장
    - 계정당 버킷 1개씩 구성
    - 버킷의 이름은 고유해야 한다 (글로벌 전체 기준)
    - 버킷 내의 특정 경로는 /가 아닌 경로명부터 작성
        '''
            bronze/ : O
            /bronze/ : X => 경로가 2단계 생성됨 (2 depth)
        '''

# AWS Fargate
- ECS, EKS 내부에서 실행 환경에 대한 선택 옵션
- 관리 콘솔이 AWS에서는 없음
- 특징
    - EC2와 같이 직접 구성하는 서비스 X
    - 이미지 생성 => ECR 등록 => 필요시 ECS를 이용하여 컨테이너 직접 실행 -> `서버리스` 방식으로 실행
    - 비용 가장 저렴
    - 구성 => 테라폼 구성 (인프라 구성)

# 로그 생성기
- 로그 포멧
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

## 로그 방생
- 고려 사항
    - 실제 샘플 데이터, 발생 빈도 등 상황 사전에 인지하면 유리(실제적 데이터 구성)
    - 시간대 별 가중치 
    - 평일/주말 가중치
    - 간헐적 부스터 발생(트레픽 상승)
- ex
    - 이커머스 : 점심/저녁 시간대 트레픽 증가, 주말 감소
    - 금융 : 평일 주간 시간 증가. 주말 감소
    - 팩토리 : 24시간 일정,
    - 게임 : 저녁/야간 피크, 주말 증가세
    - 이런 트레픽은 2배 3배 등 설정하여 가중 처리 필요

## 오염 데이터
- 비율 지정 -> 3% 비율로 생산 등 구성 가능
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
            Bronze Layer (raw 데이터 적재, s3 저장)
                  │
          ETL / ELT Processing
      Pandas / Polars / Spark   <- Ai에게 요청해서 구성, 챕터 4에서 진행
                  │
                Silver
                  │
                Gold
                  │
    Athena / OpenSearch / BI    <- 데이터를 필요로 하는 고객에게 전달
```
```

- 간략
```
Fargate(python + ecs 등) -> Kinesis -> firehose -> S3(Bronze Layer)
```