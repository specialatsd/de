'''
목표 : csv 동적 생성(데이터) 후 s3 업로드
task : 하이브리드 스타일
'''

# 1. 모듈 가져오기
from datetime import timedelta
import pendulum
from airflow.sdk import dag, task
from airflow.providers.amazon.aws.transfers.local_to_s3 import LocalFilesystemToS3Operator
from airflow.providers.amazon.aws.hooks.s3 import S3Hook
# dags 하위에 존재하는 모든 dag는 dags 폴더 하위로 위치가 인지됨 -> 모듈 가져오기는 dags부터 위치를 설정하면 됨
from common import AWS_CONN_ID, BUCKET_NAME

# 2. 전역변수
KST = pendulum.timezone("Asia/Seoul")
AWS_CONN_ID = "aws_default"         
BUCKET_NAME = "ai-cp2-06-bk"        
UPLOAD_FILE_NAME = "sensor_data.csv"      
LOCAL_PATH = f"/opt/airflow/dags/data/{UPLOAD_FILE_NAME}"

# 3. DAG 정의
@dag(
     dag_id         = "09_aws_s3_producer",         # 수정
     description    = "생성된 데이터를 s3에 업로드",  # 수정 
     default_args   =  {
        "owner"             : "ai-cp2-06", 
        "depends_on_past"   : False,       
        "retries"           : 1,           
        "retry_delay"       : timedelta(minutes=1),  
    },
     schedule       = "@daily",        
     start_date     = pendulum.datetime(2026, 12, 21, tz=KST),
     catchup        = False,           
     tags           = ["s3", "aws", "producer"] # 수정 
)
def aws_s3_producer():
    pass
    # 3-1. task 선언 및 생성
    # 3-2. 의존성

# 4. DAG 객체 생성
aws_s3_producer()