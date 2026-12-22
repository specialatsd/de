'''
- Task 구성은 하이브리드 (Taskflow + Operator)
- Mysql rdb를 활용 (도커 컴포즈에 서비스 추가) => ETL(나름) 구성
- task : create_table -> 더미 데이터 insert -> extract -> transform -> load
- 데이터 : 오븐 센서 데이터 3건, 화|섭씨 데이터를 서로 컨버전 처리, xcom연계(소량)
'''

# 1. 모듈 가져오기
from datetime import timedelta
import pendulum
from airflow.sdk import dag, task, get_current_context
# SQL 관련 오퍼레이터 획득
from airflow.providers.common.sql.operators.sql import SQLExecuteQueryOperator
from common.sensor import CREATE_SENSOR_TABLE, extract_rows, transform_rows, load_rows
# import common.sensor as cs
# cs.extract_rows

# 2. 전역변수 (옵션)
KST = pendulum.timezone("Asia/Seoul") # 한국 표준시

# 3. DAG 정의
@dag(
     dag_id         = "05_mysql_etl",         # 수정
     description    = "mysql 대상으로한 ETL",  # 수정 
     default_args   =  {
        "owner"             : "ai-cp2-06", 
        "depends_on_past"   : False,       
        "retries"           : 1,           
        "retry_delay"       : timedelta(minutes=1),  
    },
     schedule       = "@once",        
     start_date     = pendulum.datetime(2026, 12, 21, tz=KST),
     catchup        = False,           
     tags           = ["mysql", "etl"] # 수정 
)
def mysql_etl():
    # 3-1. TASK 정의 -> 수행 순서대로 정의할 필요 X
    create_table = SQLExecuteQueryOperator(
        task_id="create_table_task",
        conn_id="mysql_default",
        sql    = CREATE_SENSOR_TABLE
    )

    @task(task_id="extract")
    def extract():
        return extract_rows(get_current_context())

    @task(task_id="transform")
    def transform( rows ):
        # 획득한 데이터를 변환처리(전처리) -> 화씨데이터 구성
        return transform_rows( rows )
    
    @task(task_id="load")
    def load( rows ):
        load_rows( rows )

    # # 3-2. TASK 생성 (하이브리드 방식, taskflow + operator)
    raw = extract()
    processed = transform( raw ) # Xcom 사용
    load( processed ) # Xcom 사용

    # # 3-3. TASK 의존성(수행순서)
    # # create_table >> extract() >> transform() >> load()
    create_table >> raw


# 4. DAG 생성
mysql_etl()