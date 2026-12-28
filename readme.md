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