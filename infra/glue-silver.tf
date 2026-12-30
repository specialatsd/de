# [실버 추가] AWS Glue Data Catalog, 데이터베이스와 테이블/스키마 제공하는 기능 정의 -> 추후 Athena에서 쿼리(SQL) 사용시 활용됨
# 1. 데이터베이스 구성
resource "aws_glue_catalog_database" "silver" {
  name = "${ lower(replace(var.project_name, "-", "_"))}_silver_glue_db"
}

# 2. 테이블 구성 -> 스키마 완료 -> 기반으로 parquet 형태로 데이터 구성 시 논리적인 테이블 베이스가 됨
#   추후 이 구조를 기반으로 SQL을 수행하여 집계, 통계, 등등 골드 레이어에서 활용할 수 있음
resource "aws_glue_catalog_table" "silver" {
  # 1. 메타 정보
  name              = "silver_logs_tbl"
  database_name     = aws_glue_catalog_database.silver.name
  table_type        = "EXTERNAL_TABLE" # 테이블의 원데이터는 => s3 => 외부에 존재함
  # 2. 파라미터 지정
  parameters        = {
    # 실 데이터가 glue 외부에 있다는 설정
    EXTERNAL              = "TRUE"
    # parquet 압축 형식으로 지정 SNAPPY : 빠른 속도에 초점
    "parquet.compression" = "SNAPPY"
    # 파티션을 활성화 하겠다, 파티션되어서 데이터는 저장 되어 있다
    "projection.enabled"  = "true"

    # 파티션 정보 year, month, day, hour => 타입, 값 범위 지정
    "projection.year.type"  = "integer"
    "projection.year.range" = "2026,2040"

    "projection.month.type"   = "integer"
    "projection.month.range"  = "1,12"
    "projection.month.digits" = "2"

    "projection.day.type"   = "integer"
    "projection.day.range"  = "1,31"
    "projection.day.digits" = "2"

    "projection.hour.type"   = "integer"
    "projection.hour.range"  = "0,23"
    "projection.hour.digits" = "2"

    # 파티션 s3 경로 규칙 => ${year}를 통째로 전달하기 위해서 $를 다시 붙임 $${year}
    "storage.location.template" = "s3://${aws_s3_bucket.data.bucket}/silver/year=$${year}/month=$${month}/day=$${day}/hour=$${hour}"
  }
  # 3. 실제 데이터의 위치, 형식, 스키마 등등 정보 세팅 -> 컬럼
  storage_descriptor {
    # 데이터가 저장되는 실제 경로의 root
    location        = "s3://${aws_s3_bucket.data.bucket}/silver/"
    # Parquet 형식을 지정. s3에 저장되는 파일의 형태
    input_format    = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetInputFormat"
    output_format   = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetOutputFormat"
    # Parquet 형식을 기반으로 내부 압축은 SNAPPY 포멧 적용 => 압축사용 표기
    compressed = true

    # parquet 파일과 glue/athena 등 테이블 간 데이터 구조를 해석하는 역할
    ser_de_info {
      # 식별용 이름
      name                  = "silver-parquet"
      # 데이터 해석용 지정 ser: 직렬 de: 역직렬 => 해석용 라이브러리
      serialization_library = "org.apache.hadoop.hive.ql.io.parquet.serde.ParquetHiveSerDe"
    }

    # silver 데이터의 공통 스키마 (도메인 별로 동일)
    # 예시 : {"schema_version":"1.0","record_type":"application_log","event_id":"ee87f936-5933-45b0-947e-070b294d663c","trace_id":"2ec3f906c4a04a9ea356d0780cf52175","run_id":"local-2915921377","occurred_at":"2026-12-29T15:52:02.097+09:00","generated_at_utc":"2026-12-29T06:52:02.098+00:00","domain":"finance","event_type":"balance_inquiry","service":{"name":"finance-api","environment":"simulation","instance_id":"sim-14"},"client":{"ip":"202.140.179.16","user_agent":"Mozilla/5.0 Chrome/151.0 Android/15","device_id":"d28604a493694635"},"request":{"method":"GET","path":"/api/accounts/balance","request_bytes":459},"response":{"status_code":200,"latency_ms":75,"response_bytes":15859},"data":{"transaction_id":"txn_9e1106b247d842d498","customer_id":"cus_708996","account_id":"acc_55274774","channel":"web","currency":"KRW","risk_score":5.56,"amount":211000,"balance":49542000}}
    columns {
      name = "schema_version"
      type = "string"
    }

    columns {
      name = "record_type"
      type = "string"
    }

    columns {
      name = "event_id"
      type = "string"
    }

    columns {
      name = "trace_id"
      type = "string"
    }

    columns {
      name = "run_id"
      type = "string"
    }

    columns {
      name = "occurred_at"
      type = "string"
    }

    columns {
      name = "generated_at_utc"
      type = "string"
    }

    columns {
      name = "domain"
      type = "string"
    }

    columns {
      name = "event_type"
      type = "string"
    }

    # silver 데이터 구성 중 중첩 스키마 해당됨 : { "":{} } => struct
    # { "service":{"name":"", "environment":""} }
    columns {
      name = "service"
      type = "struct<name:string,environment:string,instance_id:string>"
    }

    columns {
      name = "client"
      type = "struct<ip:string,user_agent:string,device_id:string>"
    }

    columns {
      name = "request"
      type = "struct<method:string,path:string,request_bytes:bigint>"
    }

    columns {
      name = "response"
      type = "struct<status_code:int,latency_ms:bigint,response_bytes:bigint>"
    }

    # 도메인 별로 상이하게 구성되는 파트 => 모든 도메인의 키들을 다 등록 => 없으면 결측, 있으면 값 세팅
    columns {
      name = "data"
      type = "struct<user_id:string,session_id:string,product_id:string,category:string,quantity:bigint,unit_price:bigint,currency:string,campaign:string,keyword:string,result_count:bigint,order_id:string,total_amount:bigint,payment_method:string,payment_result:string,transaction_id:string,customer_id:string,account_id:string,channel:string,risk_score:double,amount:bigint,merchant_id:string,merchant_category:string,authorization_result:string,destination_bank:string,destination_account_token:string,transfer_result:string,balance:bigint,auth_method:string,login_result:string,player_id:string,server_region:string,player_level:bigint,ping_ms:bigint,platform:string,match_id:string,mode:string,party_size:bigint,result:string,score:bigint,duration_seconds:bigint,item_id:string,currency_type:string,purchase_result:string,quest_id:string,reward_xp:bigint,reward_gold:bigint,plant_id:string,line_id:string,equipment_id:string,equipment_type:string,message_id:string,temperature_c:double,vibration_mm_s:double,pressure_bar:double,rpm:bigint,state:string,runtime_seconds:bigint,lot_id:string,sample_size:bigint,defect_count:bigint,quality_result:string,alarm_code:string,severity:string,acknowledged:boolean,maintenance_type:string,technician_id:string,downtime_minutes:bigint>"
    }

    columns {
      name = "_silver"
      type = "struct<layer:string,processor:string,schema_version:string,processed_at:string>"
    }
  }

  # 4. 키 설정 (파티션의로 데이터가 배치 => year, month, day, hour => 열검색 사용 적절 구성)
  #    열검색을 위해서 파티션 설정 => 키 등록
  partition_keys {
    name = "year"
    type = "string"
  }
  partition_keys {
    name = "month"
    type = "string"
  }
  partition_keys {
    name = "day"
    type = "string"
  }
  partition_keys {
    name = "hour"
    type = "string"
  }
}