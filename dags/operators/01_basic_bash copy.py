'''
airflow 1.x 오퍼레이터 중심 코드
'''

# 1. 모듈 가져오기
# 시간 간격표현, 차이 계산 등
from datetime import timedelta
import pendulum
# 1.x 등 하위 버전의 위치가 상이함. 현재 3.x를 설치하였으므로 이부분은 따라감
from airflow.sdk import dag
# bash 실행 전용. 명령은 bash command로 지정
from airflow.providers.standard.operators.bash import BashOperator

# 필요시 외부에서 구성하는 변수값들
defalut_args = {
    "owner"             : "ai-cp2-06", # 소유주 메타 정보
    "depends_on_past"   : False,       # 이번 DAG의 실행이 이전 DAG의 실행 성공을 대기하도록 강제 x
    "retries"           : 1,           # Task 실패시 최초 시도 이외에 최대 1회 재시도 허용
    "retry_delay"       : timedelta(minutes=5), # 실패 후 재시도는 5분 후에 진행 
}

# 2. dag 정의는 데코레이터 + 함수정의 구조
#    dag 큰 작업 단위
#    dag의 메타 정보 => @dag( 메타 정보 기술 )
#    dag를 구성하는 task(dag를 구성하는 작은 작업 단위, n개 존재 가능) => 함수 내부 구성
@dag(
     dag_id         = "01_basic_bash", # 고유한 값(dag들 간의 )
     description    = "Bash 오퍼레이터 실행, 오퍼레이터 패턴 확인, task간 의존성", # dag 설명
     default_args   = defalut_args,
     schedule       = "@daily",        # DAG 실행 스케줄, cron 표현식 구성 가능, 정의된 문자열
     start_date     = pendulum.datetime(2026, 12, 21, tz="Asia/Seoul"), # 현재 기준에서 과거이므로, 무조건 실행 x
     catchup        = False,           # 스케줄러 시작일 이후 누락된 스케줄을 자동 소급 실행 x
     tags           = ["bash", "basic", "operator"] # DAG 검색하기 위한 태그
)
def basic_bash():
    # 2-1. Task 정의 - 오퍼레이터 중심 코드
    # 2-1-1. 시간출력 task
    t1 = BashOperator(
        task_id="date_print",
        bash_command="date"
    )
    # 2-1-2. 5초간 잠시 대기 task
    t2 = BashOperator(
        task_id="sleep",
        bash_command="sleep 5"
    )
    # 2-1-3. 메세지 출력 task
    t3 = BashOperator(
        task_id="echo_print",
        bash_command='echo "hello airflow task"'
    )

    # 2-2. 의존성 부여, task 실행 순서 정의
    t1 >> t2 >> t3

# 3. @dag가 연결된 함수를 호출함으로써 DAG 객체 생성
bash_dag = basic_bash()