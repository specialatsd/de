##################
# 웹(API)서비스 개발
##################

# 1. 모듈 가져오기
from fastapi import FastAPI

# 2. 앱 생성
app = FastAPI()

# 3. 라우팅 구성 (특정 URL의 요청을 특정 함수가 처리 패턴정의)
@app.get("/")
def home():
    return {"msg":"홈페이지"} # 응답은 dict -> 자동으로 객체 직렬화 -> 문자열 -> json
