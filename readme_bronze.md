# 개요
- log_gen 브런치는 로그를 cloudwatch에 저장하고 있음
    - 모니터링 용도임, 데이터 파이프라인 관점에서는 불필요한 경로임
- s3에 다이렉트로 저장한다면
    - 불필요한 I/O가 아주 많이 발생(건건이 발생 -> 비용 크게 상승)
    - 작은 파일들이 많이 발생
    - 부적절함
- 실시간 스트리밍 수집 서비스 활용 -> kinesis 활용
- 데이터를 모아서 (시간 기준, 용량 기준) 한번에 s3로 저장 -> firehose 활용
- Streaming Ingestion
- 발전 방향
    - 현재 : loggen -> kinesis -> firehose(버퍼링/포멧팅(json|parquet|ice...)) -> s3
    - 발전 : loggen -> kinesis -> flink(대용량 실시간 전처리) or lambda -> kinesis -> firehose -> s3

# 목표시스템 
- 메달리온 아키텍처 기반에서 데이터 파이프라인를 구성하여 브론즈 레이어까지 구성
```
# 데이터는 단방향으로 흐름
                                    ┌→ CloudWatch Logs
                                    │   운영/디버깅
`Fargate(ECS task) log generator` ──┤
                                    │
                                    └→ Kinesis  : 실시간 데이터를 전달(성능은 샤드 수 조정, 프로비저닝 모드), 24시간 설정 보관(전송 안될경우) -> 백필 처리
                                        │
                                        │
                                        ↓
                                        Firehose  : 버퍼구성(용량, 시간) => s3에게 put (GZIP 압축하여 저장(원본:jsonl))
                                        ↓
                                        S3 : bronze layer (메달리온 아킥텍처 기반)
                                      
```

# 메달리온 아키텍쳐
- 메달리온 아키텍처(medallion Architecture)
- 데이터 레이크하우스에서 데이터를 브론즈(Bronze) -> 실버(Silver) -> 골드(Gold) 세 계층으로 나누어 
`점진적으로 정제하고 품질을 높이는 데이터 설계 패턴`
- 3계층
    - [*]브론즈(Bronze, 원시데이터) :
        - 수집한 원본을 거의 변형 없이 적재하는 구간
        - 오염데이터는 별도 관리

    - 실버(Silver, 정제·표준화 데이터) :
        - 중복 제거, 결측치·이상치 처리, 스키마 검증, 시간대/형식 표준화, 소스 간 조인을 거쳐 전사 기준의 '단일 진실 공급원(Single Source of Truth)'
        - pandas/polars/spark 등 데이터 처리 모듈 필요
        - 처리 시간 및 빈도에 따라 airflow 가동
        - athena, opensearch, pandas/polars/spark => lambda, spark(emr)등 서비스 활용

    - 골드(Gold, 비지니스 최적화 데이터) :
        - 모델 학습용, 데이터 분석용, 대시보드(관제)용, 보고서기반(의사결정을 위한)등 ... 
        - athena, opensearch, pandas/polars/spark => lambda, spark(emr)등 서비스 활용


# 인프라 구성 (업데이트)
```
- 기존 => 관련된 인프라 요소 수정
    - [v]variable.tf    # 수정/추가     
    - [v]version.tf        
    - [v]provider.tf    # 1. 수정/추가
    - [v]locals.tf      # 4. 수정/추가
    - [v]vpc.tf       
    - [v]sg.tf         
    - [v]iam.tf         # 수정/추가 (firehose 관련, ecs task -> kinesis put)
    - [v]logs.tf       
    - [v]ecr.tf        
    - [v]ecs.tf         # 수정/추가
    - [v]output.tf         # 수정/추가
- 추가
    - [v]kinesis.tf     # 3. 신규 구성
    - [v]firehose.tf
    - [v]s3.tf          # 2. 신규 구성
```

# 로그제너레이터
- ECS Task => Kinesis 전송 => 필요패키지 추가
- 패키지 추가
    ```
    boto3   # AWS SDK 패키지
    ```

- requirements.txt
    - `boto3` 추가
- 영향을 받는 py들 일부 조정
    - config.py
        - 환경변수
    - output.py
        - 출력의 방향을 kinesis 추가
    - main.py
        - 매개변수 조정

# 절차
```
# 세팅 (인프라 구성 완료)
setup.bat

# 로그 발생
.\scripts/run-generator.bat ecommerce 10 5 0.01 1 ap-northeast-2 1

# 데이터 파이프라인 흐름 대시보드 확인(KINESIS, FIREHOSE : 모니터링)

# 로그 확인 (S3에 적재된 파일, 파티션, 다운로드 압축 해제 후 실제 내용)
- 파티션 : 버킷/bronze/year=2026/month=12/day=29/hour=15
- 실시간 로그 확인(cloudwatch 기준)
aws logs tail "/aws/ai-cp2-06-loggen" --follow --region "ap-northeast-2"
```