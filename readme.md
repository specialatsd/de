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