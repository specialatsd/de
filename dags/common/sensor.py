'''
- 센서 데이터 더미 구성
- 테이블 생성 sql등 필요한 사전 데이터, 쿼리문 등 준비
'''

# 센서 데이터를 담은 테이블 생성 쿼리
CREATE_SENSOR_TABLE = """
CREATE TABLE IF NOT EXISTS sensor_readings (
    id INT AUTO_INCREMENT PRIMARY KEY,
    sensor_id VARCHAR(50) NOT NULL,
    timestamp DATETIME NOT NULL,
    temperature_c FLOAT NOT NULL,
    temperature_f FLOAT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_sensor_timestamp (sensor_id, timestamp)
);
"""

from datetime import timezone

# Extract 전용 함수
def extract_rows( context ):
    # 편의상 센서기기에서 발생한 시간으로 세팅 x => 실습상 task 가동 시간으로 임의 설정했음(연습)
    # 센서데이터를 수집한 시간을 ti의 실행시간 등 활용
    # 논리날짜 없으면 dag_run 시작일 시간
    base        = context.get("logical_date") or context[ "dag_run" ].start_date
    # 기준시간 => UTC 변환 => MYSQL용 DATETIME 문자열 포멧팅
    timestamp   = base.astimezone(timezone.utc).strftime("%Y-%m-%d %H:%M:%S")
    # 더미데이터 (팩토리 내 3개 센서 데이터를 한번에 구성 -> 반환, 더미)
    # 섭씨 데이터만 구성 => transform에서 화씨 데이터를 처리
    rows = [
        {
            "sensor_id":    "oven-sonsor-01",
            "timestamp":    timestamp,
            "temperature_c": 150.0
        },
        {
            "sensor_id":    "oven-sonsor-02",
            "timestamp":    timestamp,
            "temperature_c": 145.0
        },
        {
            "sensor_id":    "oven-sonsor-03",
            "timestamp":    timestamp,
            "temperature_c": 200.0
        }
    ]
    return rows

def transform_rows( rows ):
    # 섭씨 온도값 => 공식 => 화씨 온도값 계산 후 세팅
    # 공식 : °F = (°C × 1.8) + 32, °C = (°F − 32) ÷ 1.8
    for row in rows:
        # 데이터 1개 추출
        row["temperature_f"] =  (row["temperature_c"] * 1.8) + 32
    return rows

def load_rows( rows ):
    # 데이터 insert 처리 (airflow에서 진행)
    # 1. 모듈가져오기
    from airflow.providers.mysql.hooks.mysql import MySqlHook
    # 2. sql 구성
    # 짧은 시간에 중복데이터(키 기준)가 발생시 나중 데이터로 업데이트 처리 옵션 추가
    # 현재 구조상으로 절대 발생 안되고, 실제 상황에서 그럴 수 있다
    sql = """
        insert into sensor_readings
            (sensor_id, timestamp, temperature_c, temperature_f)
        values
            (%s,%s,%s,%s)
        on duplicate key update temperature_c=%s, temperature_f=%s
    """
    # 3. 훅 준비
    hook = MySqlHook(mysql_conn_id="mysql_default")
    
    # 4. 데이터 삽입(db에 적재), 단순하게 구성, 3번 처리
    for row in rows:
        # 보수적으로 값을 float() 타입 변환 처리했음
        # c,f 변수를 추출한 이유는 2곳 이상 사용되기 때문임
        c = float(row["temperature_c"])
        f = float(row["temperature_f"])
        hook.run(sql, parameters=(row["sensor_id"], row["timestamp"], c, f, c, f))

    # 5. 로그출력(예외처리, 실제 처리된 개수 조회 등등 모두 제외했음)
    print(f"load 처리 완료: {len(rows)}건 처리")
    pass

# 경로 구성 등 관리 전문 라이브러리 사용
from pathlib import Path
import json
import pandas as pd

# 데이터 저장위치 지정. 컨테이너를 고려하여 위치 지정 -> 호스트PC와 공유되어 노출 됨
DATA_DIR = Path("/opt/airflow/data") # data 폴더가 없으면 생성됨(즉시, 파일 생성 시 생성되거나)
COLS     = ["sensor_id","timestamp","temperature_c","temperature_f"]

# [{},{},...] => json 파일 저장
def save_json( rows, context ):
    # 저장 경로 구성(dag별, run_id별로 관리하도록 구성)
    path = DATA_DIR / context["dag"].dag_id / context["run_id"] / "sensor.json"
    # 디렉토리 구성
    path.parent.mkdir(parents=True, exist_ok=True)
    # 파일 생성
    path.write_text( json.dumps(rows, indent=2), encoding="utf-8" )
    # 경로 반환
    return str(path)

def json_to_csv( json_path ):
    json_path = Path( json_path )
    
    # 1. json_path 경로에 있는 json 파일 로드 => list[dict]
    rows = json.loads( json_path.read_text(encoding="utf-8") )
    
    # 2. transform_rows()처리 : 화씨 세팅
    rows = transform_rows( rows )
    
    # 3. df로 구성 -> csv로 저장
    csv_path = json_path.with_suffix(".csv") # 확장자 교체
    pd.DataFrame( rows, columns=COLS).to_csv( csv_path, index=False )
    # print( df )

    # 5. csv 경로 반환
    return str(csv_path)

def load_csv( csv_path ):
    # csv->df->list[dict]
    rows = pd.read_csv(Path( csv_path )).to_dict("records")
    # 디비 저장
    load_rows( rows )