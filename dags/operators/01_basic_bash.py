'''
airflow 1.x 오퍼레이터 중심 코드
'''

# 1. 모듈 가져오기
# 시간 간격표현, 차이 계산 등
from datetime import timedelta
# 1.x 등 하위 버전의 위치가 상이함. 현재 3.x를 설치하였으므로 이부분은 따라감
from airflow.sdk import dag
# bash 실행 전용. 명령은 bash command로 지정
from airflow.providers.standard.operators.bash import BashOperator

# 2. dag 정의는 데코레이터 + 함수정의 구조
@dag()
def basic_bash():
    pass

# 3. @dag가 연결된 함수를 호출함으로써 DAG 객체 생성
bash_dag() = basic_bash()