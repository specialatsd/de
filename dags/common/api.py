'''
sql,, 서버통신 등 필요한 모듈 제공
'''
# 1. 모듈 가져오기
import json
import os
from urllib.request import Request, urlopen
from airflow.providers.mysql.hooks.mysql import MySqlHook

# 2. 전역변수
API_SERVER_URL = "http://ai-api-server:8000/predict" # host는 도커컴포즈의 서비스명
MYSQL_CONN_ID  = "mysql_default"    # airflow 대시보드 사전 등록했음
# 고객 테이블
CREATE_USERS = """
CREATE TABLE IF NOT EXISTS demo_credit_users (
    user_id VARCHAR(50) PRIMARY KEY,
    income INT NOT NULL,
    loan_amt INT NOT NULL,
    credit_score INT NULL,
    grade VARCHAR(1) NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);
"""

# 더미 고객 데이터
DUMMY_USERS = [
    ("demo-1001", 10000, 5000),
    ("demo-1002", 35000, 10000),
    ("demo-1003", 70000, 20000),
]

# 테이블 초기화, 더미 데이터 삽입
def init():
    pass
# 고객 정보 추출
def extract():
    pass
# 신용평가 진행
def transform( users ):
    pass
# 신용 평가 내용 고객 데이터에 반영(업데이트)
def load( results ):
    pass