# 1. 모듈 가져오기
from datetime import timedelta
import pendulum
from airflow.sdk import dag, task, get_current_context
# 다른 DAG 구동을 위한 오퍼레이터 가져오기
from airflow.providers.standard.operators.trigger_dagrun import TriggerDagRunOperator
from common.sensor import extract_rows, save_json


# 2. 전역변수 (옵션)
KST = pendulum.timezone("Asia/Seoul") # 한국 표준시

# 3. DAG 정의
@dag(
     dag_id         = "06_multi_dag_1_extract",         # 수정
     description    = "multi_dag_extract",  # 수정 
     default_args   =  {
        "owner"             : "ai-cp2-06", 
        "depends_on_past"   : False,       
        "retries"           : 1,           
        "retry_delay"       : timedelta(minutes=1),  
    },
     schedule       = "@once",        
     start_date     = pendulum.datetime(2026, 12, 21, tz=KST),
     catchup        = False,           
     tags           = ["mulit", "dag"] # 수정 
)

def multi_dag_1_extract():
    # 3-1. extract 후 json으로 저장 후 경로 xcom 등록
    @task(task_id="extract")
    def extract():
        c = get_current_context()
        # extract 처리
        rows = extract_rows(c)
        # json 저장
        path = save_json( rows, c )
        # 저장 경로 xcom 등록
        return path

    json_path = extract()
    # 3-2. TriggerDagRunOperator를 이용하여 다음 DAG 가동
    trigger = TriggerDagRunOperator(
        task_id = "trigger_transform",
        trigger_dag_id= "06_multi_dag_2_transform", # 2번 DAG 구동하겠다 지정
        conf    = {"json_path" : json_path},        # DAG 구동시 전달할 데이터 구성
        trigger_run_id = "from__{{ run_id }}",      # 누가 2번 dag를 가동시키는지 트리거 원인(시작) id
        skip_when_already_exists=True,              # 위에서 설정한 run_id가 이미 존재하면 생략
        logical_date=None,                          # 별도의 논리적 날짜 세팅 x (run_id에 이미 존재함)
        fail_when_dag_is_paused=True,               # 대상 DAG(2번)이 pause 상태면 오류로 처리
        wait_for_completion=False                   # DAG가 완료될 때까지 대기 보장 x
    )

    # 3-3. 의존성(수행 순서)
    json_path >> trigger

    

multi_dag_1_extract()