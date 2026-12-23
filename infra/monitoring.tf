# 通知先のメールアドレスは公開リポジトリに書かず、Secret Manager から読む。
# シークレット自体は Terraform の外で一度だけ作る(記事の 3 章)
data "google_secret_manager_secret_version" "alert_email" {
  secret = "alert-email"
}

resource "google_monitoring_notification_channel" "email" {
  display_name = "tech-digest アラートメール"
  type         = "email"

  labels = {
    email_address = data.google_secret_manager_secret_version.alert_email.secret_data
  }

  depends_on = [google_project_service.this]
}

resource "google_monitoring_alert_policy" "job_failed" {
  display_name = "tech-digest: Cloud Run ジョブが失敗した"
  combiner     = "OR"

  conditions {
    display_name = "失敗したタスクが 1 件以上"

    condition_threshold {
      filter = join(" AND ", [
        "resource.type = \"cloud_run_job\"",
        "metric.type = \"run.googleapis.com/job/completed_task_attempt_count\"",
        "metric.labels.result = \"failed\"",
      ])

      comparison      = "COMPARISON_GT"
      threshold_value = 0
      duration        = "0s"

      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_SUM"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields      = ["resource.label.job_name"]
      }

      trigger {
        count = 1
      }
    }
  }

  alert_strategy {
    auto_close = "1800s"
  }

  documentation {
    mime_type = "text/markdown"
    content   = <<-EOT
      Cloud Run ジョブ(ingest / migrate)が失敗しました。

      - ログ: Cloud Run → ジョブ → 該当ジョブ → 実行履歴
      - よくある原因: DB が止まっている、Vertex AI の呼び出しエラー
    EOT
  }

  notification_channels = [google_monitoring_notification_channel.email.id]
}

resource "google_monitoring_alert_policy" "job_failed" {
  display_name = "tech-digest: Cloud Run ジョブが失敗した"
  combiner     = "OR"
  severity     = "ERROR"