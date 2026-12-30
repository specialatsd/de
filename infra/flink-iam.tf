# [실버 추가] flink 관련 권한, 실버.리젝등 관련된 firehose 관련 역활/권한

# 실버 레이어의 정상 데이터용
data "aws_iam_policy_document" "firehose_silver_assume" {
  statement {
    effect  = "Allow" # 허가
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["firehose.amazonaws.com"]
    }
  }
}
resource "aws_iam_role" "silver_firehose_role" {
  name               = "${var.project_name}-firehose-silver-role"
  assume_role_policy = data.aws_iam_policy_document.firehose_silver_assume.json
}
data "aws_iam_policy_document" "silver_policy" {
  # kinesis 읽기 권한
  statement {
    effect = "Allow" # 허가
    actions = [
      "kinesis:DescribeStream",
      "kinesis:DescribeStreamSummary",
      "kinesis:GetShardIterator",
      "kinesis:GetRecords",
      "kinesis:ListShards"
    ]
    resources = [
      # 특정 리소스에 대해서만 권한 부여
      aws_kinesis_stream.silver.arn
    ]
  }
  # s3 쓰기 권한
  statement {
    effect = "Allow" # 허가
    actions = [
      "s3:AbortMultipartUpload",
      "s3:GetBucketLocation",
      "s3:ListBucket",
      "s3:PutObject"
    ]
    resources = [
      # 해당 버킷에만 쓰기 권한 
      aws_s3_bucket.data.arn,
      "${aws_s3_bucket.data.arn}/*" # 해당 버킷 이하 모든 경로
    ]
  }
  # GLUE 관련 권한 추가 (스키마 정보 획득), JOSN(L) -> parquet 변환 처리할대 사용됨
  statement {
    effect = "Allow" # 허가
    actions = [
      "glue:GetTable",
      "glue:GetTableVersion",
      "glue:GetTableVersions"
    ]
    resources = ["*"]
  }
}
resource "aws_iam_role_policy" "firehose_silver" {
  name   = "${var.project_name}-firehose-silver-policy"
  role   = aws_iam_role.silver_firehose_role.id
  policy = data.aws_iam_policy_document.silver_policy.json
}

# 실버 레이어의 비정상 데이터용 (리젝)
data "aws_iam_policy_document" "firehose_rejected_assume" {
  statement {
    effect  = "Allow" # 허가
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["firehose.amazonaws.com"]
    }
  }
}
resource "aws_iam_role" "rejected_firehose_role" {
  name               = "${var.project_name}-firehose-rejected-role"
  assume_role_policy = data.aws_iam_policy_document.firehose_rejected_assume.json
}
data "aws_iam_policy_document" "rejected_policy" {
  # kinesis 읽기 권한
  statement {
    effect = "Allow" # 허가
    actions = [
      "kinesis:DescribeStream",
      "kinesis:DescribeStreamSummary",
      "kinesis:GetShardIterator",
      "kinesis:GetRecords",
      "kinesis:ListShards"
    ]
    resources = [
      # 특정 리소스에 대해서만 권한 부여
      aws_kinesis_stream.rejected.arn
    ]
  }
  # s3 쓰기 권한
  statement {
    effect = "Allow" # 허가
    actions = [
      "s3:AbortMultipartUpload",
      "s3:GetBucketLocation",
      "s3:ListBucket",
      "s3:PutObject"
    ]
    resources = [
      # 해당 버킷에만 쓰기 권한 
      aws_s3_bucket.data.arn,
      "${aws_s3_bucket.data.arn}/*" # 해당 버킷 이하 모든 경로
    ]
  }
  # 오류 데이터는 원본 혹은 압축하여 저장(형태 변환 x) -> glue 미사용
}
resource "aws_iam_role_policy" "firehose_rejected" {
  name   = "${var.project_name}-firehose-rejected-policy"
  role   = aws_iam_role.rejected_firehose_role.id
  policy = data.aws_iam_policy_document.rejected_policy.json
}

# flink 역할 권한 등
# flink ahems 권한 조회
data "aws_iam_policy_document" "flink_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["kinesisanalytics.amazonaws.com"]
    }
  }
}

# flink 관련 role 구성
resource "aws_iam_role" "flink" {
  name               = "${var.project_name}-flink-role"
  assume_role_policy = data.aws_iam_policy_document.flink_assume.json
}

# flink가 필요로 하는 퍼미션 추가
# flink 입력원(브론즈 kinesis), 출력원(silver/rejected kinesis), 로그(cloudwatch), 코드읽기(s3)
# 이 사항들에 대한 권한 조회
data "aws_iam_policy_document" "flink" {
  statement {
    sid    = "ReadBronzeKinesis"
    effect = "Allow"
    actions = [
      "kinesis:DescribeStream",
      "kinesis:DescribeStreamSummary",
      "kinesis:GetShardIterator",
      "kinesis:GetRecords",
      "kinesis:ListShards"
    ]
    resources = [
      aws_kinesis_stream.logs.arn
    ]
  }

  statement {
    sid    = "WriteSilverKinesis"
    effect = "Allow"
    actions = [
      "kinesis:PutRecord",
      "kinesis:PutRecords"
    ]
    resources = [
      aws_kinesis_stream.silver.arn
    ]
  }

  statement {
    sid    = "WriteRejectKinesis"
    effect = "Allow"
    actions = [
      "kinesis:PutRecord",
      "kinesis:PutRecords"
    ]
    resources = [
      aws_kinesis_stream.rejected.arn
    ]
  }

  statement {
    sid    = "ReadFlinkCode"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:GetObjectVersion"
    ]
    resources = [
      "${aws_s3_bucket.data.arn}/flink/*"
    ]
  }

  statement {
    sid    = "DescribeFlinkLog"
    effect = "Allow"
    actions = [
      "logs:DescribeLogGroups",
      "logs:DescribeLogStreams"
    ]
    resources = [
      "*"
    ]
  }

  statement {
    sid    = "WriteFlinkLog"
    effect = "Allow"
    actions = [
      "logs:PutLogEvents"
    ]
    resources = [
      "${aws_cloudwatch_log_group.flink.arn}:*"
    ]
  }
}

# role에 권한 부여
resource "aws_iam_role_policy" "flink" {
  name   = "${var.project_name}-flink-policy"
  role   = aws_iam_role.flink.id
  policy = data.aws_iam_policy_document.flink.json
}
