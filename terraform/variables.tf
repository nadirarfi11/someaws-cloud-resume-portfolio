variable "aws_region" {
  description = "Region for the bucket and the other regional resources, for example eu-west-1."
  type        = string
}

variable "project_name" {
  description = "Short name used as a prefix for resource names."
  type        = string
  default     = "resume-portfolio"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}$", var.project_name))
    error_message = "Use 2 to 31 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "domain_name" {
  description = "The domain the site is served on, for example resume.example.com. It must be inside the hosted zone below."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?([.][A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?)+$", var.domain_name))
    error_message = "Enter a domain name such as resume.example.com."
  }
}

variable "hosted_zone_id" {
  description = "ID of an existing PUBLIC Route 53 hosted zone that contains domain_name."
  type        = string

  validation {
    condition     = can(regex("^Z[A-Z0-9]{5,31}$", var.hosted_zone_id))
    error_message = "A hosted zone ID starts with Z, for example Z0000000000000000000."
  }
}

variable "site_bucket_name" {
  description = "Globally unique name for the private bucket that holds the site files."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.site_bucket_name))
    error_message = "Use 3 to 63 lowercase letters, digits, dots or hyphens."
  }
}

variable "github_repository" {
  description = "The repository allowed to deploy, as owner/name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "Use owner/name, for example your-github-user/your-repo."
  }
}

variable "github_branch" {
  description = "The branch allowed to deploy. The deploy workflow must run on this branch."
  type        = string
  default     = "main"
}

variable "existing_github_oidc_provider_arn" {
  description = "ARN of your account's existing GitHub OIDC provider. Leave empty to create it: an account can hold only one provider for this URL."
  type        = string
  default     = ""
}

variable "tags" {
  description = "Tags added to every resource that supports them."
  type        = map(string)
  default     = {}
}

variable "force_destroy" {
  description = "Set to true only to tear everything down: it lets Terraform delete the bucket together with every object and version in it. Keep false to protect your files."
  type        = bool
  default     = false
}
