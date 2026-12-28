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
UPLOAD_FILE_NAME = "sensor_data.csv"   
DATA_PATH = "/opt/airflow/data"   
LOCAL_PATH = f"{DATA_PATH}/{UPLOAD_FILE_NAME}"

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
    # 3-1. task 선언 및 생성
    # 데이터 생성 -> 임의로 구성(일종의 제너레이터, 미니멈)
    @task.bash
    def create_dummy_data_csv():
        # $(date -u +%FT%TZ) : utc 형식으로 연원일 시분초 포멧으로 시간값 출려 $()
        return f"""
            set -e                                          # 명령 실패 시 중단
            mkdir -p {DATA_PATH}                            # 저장 폴더 생성
            echo "id,timestamp,value" > {LOCAL_PATH}        # sensor_data.csv에 기록, 컬럼파트
            echo "1,$(date -u +%FT%TZ),100" >> {LOCAL_PATH} # sensor_data.csv에 기록, 데이터파트
            echo "2,$(date -u +%FT%TZ),500" >> {LOCAL_PATH} # sensor_data.csv에 기록, 데이터파트
            cat {LOCAL_PATH}                                # 생성된 내용 출력
        """
    
    upload_to_s3 = LocalFilesystemToS3Operator(
        task_id  = "upload_to_s3",  # task 고유 ID
        filename = LOCAL_PATH,      # 업로드할 로컬 파일 경로
        dest_bucket = BUCKET_NAME,  # 저장할 버킷 위치
        dest_key = UPLOAD_FILE_NAME,# 저장된 객체간 고유한 키
        aws_conn_id = AWS_CONN_ID,  # aws 연결 커넥션 정보
        replace = True              # 동일 객체가 존재하면 덮어쓰기
    )
    # 3-2. 의존성
    create_dummy_data_csv() >> upload_to_s3
    pass
# 4. DAG 객체 생성
aws_s3_producer()