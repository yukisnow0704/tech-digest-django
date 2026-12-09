resource "google_service_account" "web" {
  account_id   = "tech-digest-web"
  display_name = "tech-digest web (Next.js)"
}

resource "google_cloud_run_v2_service_iam_member" "web_invokes_api" {
  name     = google_cloud_run_v2_service.api.name
  location = var.region
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.web.email}"
}

resource "google_cloud_run_v2_service" "web" {
  name                = "tech-digest-web"
  location            = var.region
  deletion_protection = false

  template {
    service_account = google_service_account.web.email

    scaling {
      min_instance_count = 0
      max_instance_count = 2
    }

    containers {
      image = var.web_image

      resources {
        limits = {
          cpu    = "1"
          memory = "512Mi"
        }
      }

      env {
        name  = "API_BASE_URL"
        value = google_cloud_run_v2_service.api.uri
      }

      env {
        name  = "API_AUDIENCE"
        value = google_cloud_run_v2_service.api.uri
      }
    }
  }

  depends_on = [google_cloud_run_v2_service_iam_member.web_invokes_api]
}