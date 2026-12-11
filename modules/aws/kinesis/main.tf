locals {
  consumer_stream_arns = {
    for k, c in var.stream_consumers : k => c.stream_key != null ? try(aws_kinesis_stream.stream[c.stream_key].arn, null) : c.stream_arn
  }
}

resource "aws_kinesis_stream" "stream" {
  for_each = var.streams

  name                      = each.value.name
  shard_count               = each.value.shard_count
  retention_period          = each.value.retention_period
  encryption_type           = each.value.encryption_type
  kms_key_id                = each.value.kms_key_id
  enforce_consumer_deletion = each.value.enforce_consumer_deletion
  max_record_size_in_kib    = each.value.max_record_size_in_kib
  shard_level_metrics       = each.value.shard_level_metrics
  warm_throughput_mib_ps    = each.value.warm_throughput_mib_ps

  tags = merge(each.value.tags, { Name = each.value.name })

  dynamic "stream_mode_details" {
    for_each = each.value.stream_mode != null ? [each.value.stream_mode] : []
    content {
      stream_mode = stream_mode_details.value
    }
  }

  dynamic "timeouts" {
    for_each = each.value.timeouts != null ? [each.value.timeouts] : []
    content {
      create = timeouts.value.create
      update = timeouts.value.update
      delete = timeouts.value.delete
    }
  }
}

resource "aws_kinesis_stream_consumer" "consumer" {
  for_each = var.stream_consumers

  name       = each.value.name
  stream_arn = local.consumer_stream_arns[each.key]

  tags = merge(each.value.tags, { Name = each.value.name })

  lifecycle {
    precondition {
      condition     = each.value.stream_key == null ? true : contains(keys(var.streams), each.value.stream_key)
      error_message = "stream_consumer \"${each.key}\": stream_key is not a key of the streams map."
    }
  }
}
