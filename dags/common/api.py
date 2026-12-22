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
    hook = MySqlHook(mysql_conn_id=MYSQL_CONN_ID)
    # 1. 테이블 초기화
    hook.run( CREATE_USERS ) # 테이블이 없을 때에만 생성
    # 2. 더미 데이터 삽입
    for user_id, income, loan_amt in DUMMY_USERS:
        hook.run(
            "insert into demo_credit_users (user_id, income, loan_amt)"
            "values (%s,%s,%s)"
            "on duplicate key update income=%s, loan_amt=%s"
            , parameters=(user_id, income, loan_amt, income, loan_amt)
        )
    print('합성 고객 더미 데이터 입력 완료')
    '''
    # 도커에서 확인
    mysql> select * from demo_credit_users;
    +-----------+--------+----------+--------------+-------+---------------------+
    | user_id   | income | loan_amt | credit_score | grade | updated_at          |
    +-----------+--------+----------+--------------+-------+---------------------+
    | demo-1001 |  10000 |     5000 |         NULL | NULL  | 2026-12-22 07:12:21 |
    | demo-1002 |  35000 |    10000 |         NULL | NULL  | 2026-12-22 07:12:21 |
    | demo-1003 |  70000 |    20000 |         NULL | NULL  | 2026-12-22 07:12:21 |
    +-----------+--------+----------+--------------+-------+---------------------+
    '''
    pass
# 고객 정보 추출 -> 반환
def extract():
    # select * from demo_credit_users limit 3;
    hook = MySqlHook(mysql_conn_id=MYSQL_CONN_ID)
    # 쿼리 결과물 [{},{},...] 이면 베스트, 설정하거나 컨버전하거나
    # 설정 : 대시보드>관리자>커넥션>mysql_default에 접속
    # { "cursor": "DictCursor"} 추가 후 저장 => select 수행하면 데이터는 dict로 구성됨
    rows = list(hook.get_records("select user_id, income, loan_amt from demo_credit_users limit 3;"))
    print( rows )
    return rows
    pass
# 신용평가 진행
def transform( users ):
    # users :[{},{},...] => 문자열로 구성 (객체 직렬화)
    # 요청 객체 준비
    request = Request( 
        url = API_SERVER_URL,
        data= json.dumps(users).encode("utf-8"),        # 데이터를 문자열화 하여 세팅
        headers= {"Content-Type": "application/json"},  # 데이터가 json임을 서버 측에게 알려줌
        method= "POST"
    )
    # 전송 -> I/O -> 예외상황 발생할 수 있다, close() 닫기를 반드시 해야 한다 -> 자동 close() => with문
    with urlopen(request, timeout=10) as res:
        return json.load(res) # 객체 역직렬화 (응답의 결과 => 문자열 => [{},{},...])
    pass
# 신용 평가 내용 고객 데이터에 반영(업데이트)
def load( results ):
    # 훅 -> 커넥션 객체
    conn = MySqlHook(mysql_conn_id=MYSQL_CONN_ID).get_conn()
    # 커넥션 객체 -> 커서(쿼리 처리 담당)
    try:
        with conn.cursor() as cursor:
            sql     = (
                "update demo_credit_users "
                "set credit_score=%s, grade=%s where user_id=%s"
            ) 
            # [ (값, 값, 값), (),...]
            params  = [
                (user["credit_score"], user["grade"], user["user_id"])
                for user in results
            ]
            cursor.executemany(sql, params)
            conn.commit()
    except Exception as e:
        conn.rollback()
        print("오류처리", e)
        raise
    else:
        print("정상처리")
    finally:
        print("뒷정리")
        conn.close()
    pass

'''
# 최종 결과 조회
mysql> select * from demo_credit_users;
+-----------+--------+----------+--------------+-------+---------------------+
| user_id   | income | loan_amt | credit_score | grade | updated_at          |
+-----------+--------+----------+--------------+-------+---------------------+
| demo-1001 |  10000 |     5000 |          585 | C     | 2026-12-22 08:05:02 |
| demo-1002 |  35000 |    10000 |          771 | B     | 2026-12-22 08:05:02 |
| demo-1003 |  70000 |    20000 |          990 | S     | 2026-12-22 08:05:02 |
+-----------+--------+----------+--------------+-------+---------------------+
3 rows in set (0.00 sec)
'''