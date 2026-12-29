variable "alert_email" {
  description = "Email address that receives alarm notifications."
  type        = string
}

resource "aws_sns_topic" "alerts" {
  name = "${var.project_name}-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = "${var.project_name}-cpu-high"
  alarm_description   = "Average CPU above 70% for 10 minutes."
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  dimensions          = { InstanceId = aws_instance.app.id }
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  threshold           = 70
  comparison_operator = "GreaterThanThreshold"
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_dashboard" "app" {
  dashboard_name = var.project_name

  dashboard_body = jsonencode({
    widgets = [
      for i, w in [
        { title = "CPU utilization (%)", metrics = ["CPUUtilization"], stat = "Average" },
        { title = "Network traffic (bytes)", metrics = ["NetworkIn", "NetworkOut"], stat = "Sum" },
        { title = "Failed status checks", metrics = ["StatusCheckFailed"], stat = "Maximum" },
        ] : {
        type   = "metric"
        x      = i * 8
        y      = 0
        width  = 8
        height = 6
        properties = {
          title   = w.title
          region  = var.aws_region
          stat    = w.stat
          period  = 300
          view    = "timeSeries"
          metrics = [for m in w.metrics : ["AWS/EC2", m, "InstanceId", aws_instance.app.id]]
        }
      }
    ]
  })
}
