# 출력
output "ecs_cluster_name" {
  value = aws_ecs_cluster.generator.name
}

output "ecr_repository_url" {
  value = aws_ecr_repository.generator.repository_url
}

output "cloudwatch_log_group" {
  value = aws_cloudwatch_log_group.generator.name
}

output "ecs_task_definition_arn" {
  value = aws_ecs_task_definition.generator.arn
}

output "security_group_id" {
  value = aws_security_group.fargate.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

# [브론즈 추가]
output "kinesis_stream_name" {
  value = aws_kinesis_stream.logs.name
}

output "kinesis_stream_arn" {
  value = aws_kinesis_stream.logs.arn
}

output "firehose_name" {
  value = aws_kinesis_firehose_delivery_stream.logs.name
}

output "s3_bucket_name" {
  value = aws_s3_bucket.data.bucket
}

