'''
- 신용(레벨)평가(데이터 전송->서버평가(패턴(공식)|AI평가->응답)) -> 고객데이터(하루동안 쌓인)를 밤 00시에 돌려서 -> 고객 등급 갱신(업데이트)
'''

from datetime import timedelta
import pendulum
from airflow.sdk import dag, task, get_current_context
from common.api import *

KST = pendulum.timezone("Asia/Seoul")

@dag(
     dag_id         = "07_api_server_used",         # 수정
     description    = "합성 고객 데이터 활용 fastapi 연계, 신용(레벨)평가 업데이트",  # 수정 
     default_args   =  {
        "owner"             : "ai-cp2-06", 
        "depends_on_past"   : False,       
        "retries"           : 1,           
        "retry_delay"       : timedelta(minutes=1),  
    },
     schedule       = "@daily",        
     start_date     = pendulum.datetime(2026, 12, 21, tz=KST),
     catchup        = False,           
     tags           = ["api", "dag"] # 수정 
)

def api_server_used():
    # 1. 고객 테이블 생성, 더미 데이터(기초 합성 데이터) 삽입
    @task(task_id="init_table_insert_user_task")
    def init_table_insert_user_task():
        init()
        pass

    # 2. 조건에 해당되는 고객 데이터 획득 -> 고객 정보 xcom 게시(임시)
    @task(task_id="extract_user_task")
    def extract_user_task():
        return extract()
    
    # 3. 데이터를 고객 평가 api(서버)를 이용하여 전송 -> 결과 -> Xcom 저장(임시)
    @task(task_id="transform_user_task")
    def transform_user_task( users ):
        return transform( users )
    
    # 4. 해당 내용을 고객 테이블에 업데이트 -> 고객 신용평가 점수 신규 적용/업데이트 반영
    @task(task_id="load_user_task")
    def load_user_task( results ):
        load( results )

    # 6. task 생성
    created = init_table_insert_user_task()
    users = extract_user_task()
    results = transform_user_task(users)
    load_user_task(results)

    # 7. 의존성, xcom을 사용하는 특성 활용
    created >> users

api_server_used()