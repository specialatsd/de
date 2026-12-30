# [실버 추가] flink 리소스 구성
locals {
  # flink 앱 로컬 경로
  # "${path.module} : ~/infra
  flink_artifact_path = "${path.module}/../flink/target/flink-silver.zip"
  # zip 내용에 MD5 해시 계산 -> 코드가 변경되었는지 식별 용도 활용
  flink_artifact_hash = filemd5(local.flink_artifact_path)

  # flink 관련
  flink_application_name = "${var.project_name}-silver-flink"
  flink_log_group_name = "/aws/kinesis-analytics/${var.project_name}-silver-flink"
  flink_log_stream_name = "${var.project_name}-kinesis-analytics-log-stream"
}

# flink app -> s3에 위치
# 리소스 생성 => s3내에 객체 생성 => 파일 업로드 진행됨
resource "aws_s3_object" "flink_app" {
  bucket = aws_s3_bucket.data.id
  # 키 이름에 해시를 부여 => 해시 변경(코드 수정/재압축 등) => 재업로드 진행 => 최신코드 지정
  key = "flink/applications/flink-silver-${local.flink_artifact_hash}.zip"
  # 로컬 경로
  source = local.flink_artifact_path
  # zip 파일에 대한 해시 검사 > 소스 변화 감지
  source_hash = local.flink_artifact_hash
  # 의존성
  depends_on = [ aws_s3_bucket_public_access_block.data ]
}

# flink
resource "aws_kinesisanalyticsv2_application" "silver" {
  provider = aws.flink_no_tags
  # 역할
  service_execution_role = aws_iam_role.flink.arn
  # 이름 
  name = local.flink_application_name
  # 설명
  description = "silver kinesis using flink"
  # 런타임 환경
  runtime_environment = var.flink_runtime_environment
  # 앱 실행 여부 : true 인프라 구성 시 즉시 시행, false 직접 실행하여 처리(생성만 함)
  start_application = var.flink_start_application

  application_configuration {
    # 스냅샷 사용 x
    application_snapshot_configuration {
        snapshots_enabled = false
    }

    # 코드, 앱의 실제 위치등 (버킷, 키)
    application_code_configuration {
        code_content {
            s3_content_location {
                bucket_arn = aws_s3_bucket.data.arn
                file_key   = aws_s3_object.flink_app.key
            }
        }
        # 코드의 타입(형식)
        code_content_type = "ZIPFILE"
    }

    environment_properties {
        # application_properties.json에 설정된 id와 동일해야함
        # kinesis 설정

        # 입력에 대한 구성
        property_group {
            property_group_id = "InputStream0"
            property_map = {
                # 브론즈쪽의 kinesis arn
                "stream.arn"                 = aws_kinesis_stream.logs.arn
                # 리전
                "aws.region"                 = var.aws_region
                # 현재는 flink 가동후에 유입된 데이터만 처리하겠다
                "flink.source.init.position" = var.flink_source_init_position
            }
        }
        # 출력원 구성
        # 정상 데이터에 대한 실버 kinesis 전송
        property_group {
            property_group_id = "OutputStream0"
            property_map = {
                "stream.arn" = aws_kinesis_stream.silver.arn
                "aws.region" = var.aws_region
            }
        }
        # 비정상 데이터에 대한 rejected kinesis 전송
        property_group {
            property_group_id = "RejectStream0"
            property_map = {
                "stream.arn" = aws_kinesis_stream.rejected.arn
                "aws.region" = var.aws_region
            }
        }

        property_group {
            # 고정값 사전 준비되어 있는 예약 그룹
            property_group_id = "kinesis.analytics.flink.run.options"

            property_map = {
                # flink 앱에 대한 엔트리 포인트
                "python"  = "main.py"
                # pyflink에서 kinesis 접근 시 필요한 라이브러리 명시
                "jarfile" = "lib/pyflink-dependencies.jar"
                # 실제 변환 작업 시 관련해서 가져와야할 py 명시 -> 내부적으로 import 하여 사용하게 됨
                "pyFiles" = "transform.py"
            }
        }
    }

    # flink 엔진/어플리케이션 설정
    flink_application_configuration {
        # 장애 복구 시 체크 포인트 설정 -> aws 기본 정책 따름
        checkpoint_configuration {
        configuration_type = "DEFAULT"
        }

        # flink 로그 수집 수준(메트릭)
        monitoring_configuration {
            configuration_type = "CUSTOM" # 직접 구성
            log_level          = "INFO"   # 정보
            metrics_level      = "APPLICATION" # 어플리케이션 레벨 설정
        }

        # 병렬 처리 KPU 설정 => 비용, 예산 
        parallelism_configuration {
            configuration_type   = "CUSTOM"                        # 직접구성
            auto_scaling_enabled = true                            # 
            parallelism          = var.flink_parallelism
            parallelism_per_kpu  = var.flink_parallelism_per_kpu
        }
    }
  }
  
  # flink 실행 => 로그 발생 => cloudwatch 기록
  cloudwatch_logging_options {
    log_stream_arn = aws_cloudwatch_log_stream.flink.arn
  }
  depends_on = [ 
    # 역할(권한을 가진)
    aws_iam_role_policy.flink,
    # 앱 -> 실제 키
    aws_s3_object.flink_app
   ]
}