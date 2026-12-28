'''
목표
- 로컬 파일을 s3에 업로드 확인
- aws 연동 확인
'''

# 1. 모듈가져오기
from datetime import timedelta
import pendulum
from airflow.sdk import dag, task
# s3 관련 라이브러리 체크
from airflow.providers.amazon.aws.transfers.local_to_s3 import LocalFilesystemToS3Operator
from airflow.providers.amazon.aws.hooks.s3 import S3Hook

# 2. 전역변수
KST = pendulum.timezone("Asia/Seoul")

# aws 관련 상수 정의
AWS_CONN_ID = "aws_default"

# 3. DAG 정의
    # 3-1. TASK 정의
    # 3-2. TASK 생성
    # 3-3. 의존성

# 4. DAG 객체 생성