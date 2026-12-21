'''
airflow 3.x taskflow 중심 코드
'''

# 1. 모듈 가져오기
from datetime import timedelta
import pendulum
# 3.x 기준 dag, task를 sdk를 통해서 획득(경로)
from airflow.sdk import dag, task

# 필요시 외부에서 구성하는 변수값들
defalut_args = {
    "owner"             : "ai-cp2-06", 
    "depends_on_past"   : False,       
    "retries"           : 1,           
    "retry_delay"       : timedelta(minutes=5),  
}

# 2. dag 정의
@dag(
     dag_id         = "02_basic_taskflow_bash", 
     description    = "taskflow 기반 구성", 
     default_args   = defalut_args,
     schedule       = "@daily",        
     start_date     = pendulum.datetime(2026, 12, 21, tz="Asia/Seoul"),
     catchup        = False,           
     tags           = ["bash", "taskflow"] 
)
def basic_bash():
    # 2-1. Task 정의 - taskflow 사용
    # 2-1-1. 시간출력 task
    @task.bash(task_id="date_print") # BaseOperator 구성, task 정의됨
    def date_print():
        return "date"                # 리턴값이 bash 커맨드가 되고, 종류별로 상이함
    # 2-1-2. 5초간 잠시 대기 task
    @task.bash(task_id="sleep")
    def sleep():
        return "sleep 5"
    # 2-1-3. 메세지 출력 task
    @task.bash(task_id="echo_print")
    def echo_print():
        return 'echo "hello airflow task"'

    # 2-2. task 생성
    t1 = date_print()
    t2 = sleep()
    t3 = echo_print()

    # 2-3. 의존성 부여, task 실행 순서 정의
    t1 >> t2 >> t3

# 3. @dag가 연결된 함수를 호출함으로써 DAG 객체 생성
bash_dag = basic_bash()