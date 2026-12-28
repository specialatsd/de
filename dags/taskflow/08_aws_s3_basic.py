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
AWS_CONN_ID = "aws_default"         # airflow에서 aws 연동 시 필요한 커넥션 정보
BUCKET_NAME = "ai-cp2-06-bk"        # 대상 s3내 버킷(글로벌 네임스페이스이므로 고유한 이름)
UPLOAD_FILE_NAME = "costs.csv"      # 업로드 파일명
LOCAL_PATH = f"/opt/airflow/dags/data/{UPLOAD_FILE_NAME}" # 컨테이너 내부 파일 실경로


# 3. DAG 정의
@dag(
     dag_id         = "08_aws_s3_basic",         # 수정
     description    = "s3 버킷에 파일 업로드 및 엑세스",  # 수정 
     default_args   =  {
        "owner"             : "ai-cp2-06", 
        "depends_on_past"   : False,       
        "retries"           : 1,           
        "retry_delay"       : timedelta(minutes=1),  
    },
     schedule       = "@daily",        
     start_date     = pendulum.datetime(2026, 12, 21, tz=KST),
     catchup        = False,           
     tags           = ["s3", "aws"] # 수정 
)
def aws_s3_basic():
    pass
    # 3-1. 오퍼레이터형 TASK 생성
    upload_to_s3 = LocalFilesystemToS3Operator(
        task_id  = "upload_to_s3",  # task 고유 ID
        filename = LOCAL_PATH,      # 업로드할 로컬 파일 경로
        dest_bucket = BUCKET_NAME,  # 저장할 버킷 위치
        dest_key = "bronze/"+UPLOAD_FILE_NAME,# 저장된 객체간 고유한 키
        aws_conn_id = AWS_CONN_ID,  # aws 연결 커넥션 정보
        replace = True              # 동일 객체가 존재하면 덮어쓰기
    )

    # 3-2. TASK flow 스타일 task 선언
    @task
    def check_s3():
        # 실제 업로드 되었는지 체크
        hook = S3Hook(aws_conn_id=AWS_CONN_ID) # s3 연결 객체 생성
        # 체크 (실제 존재하는가?)
        result = hook.check_for_key(key="bronze/"+UPLOAD_FILE_NAME, bucket_name=BUCKET_NAME)
        # 체크 결과별로 처리
        if not result:
            # task 작업 실패 처리
            raise FileNotFoundError(f"{UPLOAD_FILE_NAME} 파일 업로드 실패")
        # 성공
        print(f"{UPLOAD_FILE_NAME} 파일 업로드 성공")

    # 3-3. 의존성, task flow  스타일의 task 생성
    upload_to_s3 >> check_s3()

# 4. DAG 객체 생성
aws_s3_basic()