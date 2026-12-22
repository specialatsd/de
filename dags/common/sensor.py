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