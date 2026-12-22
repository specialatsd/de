'''
- 고객 데이터 전달 => 평가 => 응답
- pydantic 라이브러리를 사용하여 구조, 유효성 검사등 자동 제공
- 요청 데이터 => [{},{},{}]
    [
        {
            "user_id"   : "guest01" # 고객 id
            "income"    : 50000000  # 소득
            "loan_amt"  : 100000000 # 대출 총액
        }
        ,...
    ]
- 응답 데이터 => [{},{},{}]
    [
        {
            "user_id"           : "guest01" # 고객 id
            "credit_score"      : 900       # 0점 ~ 1000점
            "grade"             : "A"       # S,A,B,C....
        }
        ,...
    ]
'''
# 1. 모듈 가져오기
from fastapi import FastAPI

# 2. 앱 생성
app = FastAPI()

# 3. 라우팅 구성 (특정 URL의 요청을 특정 함수가 처리 패턴정의)
@app.get("/")
def home():
    return {"msg":"홈페이지"} # 응답은 dict -> 자동으로 객체 직렬화 -> 문자열 -> json
