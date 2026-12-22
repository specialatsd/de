# 1. 모듈 가져오기
from datetime import timedelta
import pendulum
from airflow.sdk import dag, task, get_current_context
from airflow.providers.standard.operators.trigger_dagrun import TriggerDagRunOperator



# 2. 전역변수 (옵션)
KST = pendulum.timezone("Asia/Seoul") # 한국 표준시

# 3. DAG 정의
@dag(
     dag_id         = "06_multi_dag_2_transform",         # 수정
     description    = "multi_dag_transform",  # 수정 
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

def multi_dag_2_transform():
    # 3-1. transform 후 csv로 저장 후 경로 xcom 등록
    
    # 3-2. TriggerDagRunOperator를 이용하여 다음 DAG 가동
    pass

multi_dag_2_transform()