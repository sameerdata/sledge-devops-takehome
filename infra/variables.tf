variable "region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Name prefix for all resources"
  type        = string
  default     = "sledge-api"
}

variable "github_repo" {
  description = "GitHub repo allowed to deploy, as owner/name"
  type        = string
  default     = "sameerdata/sledge-devops-takehome"
}
variable "offline_plan" {
  description = "Plan without real AWS credentials, using placeholder values"
  type        = bool
  default     = false
}
