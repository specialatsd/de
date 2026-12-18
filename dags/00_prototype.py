# 1. 모듈 가져오기
from airflow.sdk import dag, task
import pendulum

# 2. dag 정의
@dag(
    dag_id      = "prototype_dag",
    start_date  = pendulum.datetime(2026,12,15, tz="Asia/Seoul"),
    schedule    = None, # 스케줄이 없다 -> 강제 트리거 부여하여 실행해야함
    tags        = ["prototype", "basic"]
)

# 3. task 구성 (2버전(복잡성), 3버전 개선(심플))
def hello_task():
    @task # 함수에 붙이면 task 구성됨
    def hello():
        print( "hello airflow" )
    hello()
    # 현재 의존성 표기 x

# 4. 작동 -> task instance 구성
hello_task()