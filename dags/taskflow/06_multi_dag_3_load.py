# 1. 모듈 가져오기
from datetime import timedelta
import pendulum
from airflow.sdk import dag, task, get_current_context

# 2. 전역변수 (옵션)# 1. 모듈 가져오기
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
KST = pendulum.timezone("Asia/Seoul") # 한국 표준시

# 3. DAG 정의
@dag(
     dag_id         = "06_multi_dag_3_load",         # 수정
     description    = "multi_dag_load",  # 수정 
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

def multi_dag_3_load():


multi_dag_3_load()