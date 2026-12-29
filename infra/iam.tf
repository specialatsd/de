# Fargate는 ECR TASK 생성 > 로그 발생 > Cloudwatch에 저장
# 권한 : ECR에 등록된 이미지 -> PUSH, Cloudwatch에 저장

# 1. aws_iam_policy_document 정책 조회(data)
data "aws_iam_policy_document" "ecs_tasks_assume" {
  statement {
    effect  = "Allow" # 허가
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

# 2. aws_iam_role 역할 생성(resource)
resource "aws_iam_role" "ecs_role" {
  name               = "${var.project_name}-ecs-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume.json
}

# 3. aws_iam_role_policy_attachment 추가정책 role 연결(resource)
# 
resource "aws_iam_role_policy_attachment" "ecs_attachment" {
  role = aws_iam_role.ecs_role.name
  # aws가 사전에 준비해 둔 정책을 연결하여 필요로하는 모든 권한을 획득
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# [브론즈 추가]
# firehose 용 role/policy 추가
data "aws_iam_policy_document" "firehose_assume" {
  statement {
    effect  = "Allow" # 허가
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["firehose.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "firehose_role" {
  name               = "${var.project_name}-firehose-role"
  assume_role_policy = data.aws_iam_policy_document.firehose_assume.json
}

# firehose는 입력으로 kinesis(로 부터 읽고), 출력으로 s3(에 저장/전송), 권한
data "aws_iam_policy_document" "kinesis_firehose_s3_policy" {
  statement {
    effect = "Allow" # 허가
    actions = [
      "kinesis:DescribeStream",
      "kinesis:GetShardIterator",
      "kinesis:GetRecords",
      "kinesis:ListShards"
    ]
    resources = [
      # 특정 리소스에 대해서만 권한 부여
      aws_kinesis_stream.logs.arn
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
}
# firehose_role 에 kinesis_firehose_s3_policy를 연결하여 해당 role이 모두 사용할 수 있도록 구성
resource "aws_iam_role_policy" "firehose" {
  name   = "${var.project_name}-kinesis-firehose-s3-policy"
  role   = aws_iam_role.firehose_role.id
  policy = data.aws_iam_policy_document.kinesis_firehose_s3_policy.json
}


# ecs task -> kinesis 로그 전송 role, policy 추가 (쓰기권한)
# ecs-tasks 전체 권한을 가진 role
resource "aws_iam_role" "ecs_task_kinesis" {
  name               = "${var.project_name}-ecs-task-kinesis"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume.json
}
# kinesis에 데이터를 put 하는 권한 획득
data "aws_iam_policy_document" "ecs_task_kinesis" {
  # kinesis 쓰기 권한
  statement {
    effect = "Allow" # 허가
    actions = [
      "kinesis:PutRecords",
      "kinesis:PutRecord"
    ]
    resources = [
      # 특정 리소스에 대해서만 권한 부여
      aws_kinesis_stream.logs.arn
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
}

# firehose_role 에 kinesis_firehose_s3_policy를 연결하여 해당 role이 모두 사용할 수 있도록 구성
resource "aws_iam_role_policy" "ecs_task_kinesis" {
  name   = "${var.project_name}-kinesis-write"
  role   = aws_iam_role.ecs_task_kinesis.id
  policy = data.aws_iam_policy_document.ecs_task_kinesis.json
}