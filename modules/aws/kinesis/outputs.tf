output "stream_names" {
  description = "Map of stream key => stream name (the import ID)."
  value       = { for k, s in aws_kinesis_stream.stream : k => s.name }
}

output "stream_arns" {
  description = "Map of stream key => stream ARN."
  value       = { for k, s in aws_kinesis_stream.stream : k => s.arn }
}

output "stream_ids" {
  description = "Map of stream key => stream ID (same as the stream ARN)."
  value       = { for k, s in aws_kinesis_stream.stream : k => s.id }
}

output "consumer_arns" {
  description = "Map of consumer key => consumer ARN."
  value       = { for k, c in aws_kinesis_stream_consumer.consumer : k => c.arn }
}

output "consumer_creation_timestamps" {
  description = "Map of consumer key => consumer creation timestamp."
  value       = { for k, c in aws_kinesis_stream_consumer.consumer : k => c.creation_timestamp }
}
