# Run plan-only tests without AWS credentials, including on Terraform 1.6.
provider "aws" {
  region                      = "eu-west-1"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
}

variables {
  name                  = "example"
  create_security_group = false
  subnets               = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  web_acl_arn           = "arn:aws:wafv2:eu-west-1:123456789012:regional/webacl/example/11111111-2222-3333-4444-555555555555"
}

run "no_association_by_default" {
  command = plan

  assert {
    condition     = length(aws_lb.this) == 1 && length(aws_wafv2_web_acl_association.this) == 0
    error_message = "Providing a web ACL ARN alone should not create an association."
  }
}

run "associate_web_acl" {
  command = plan

  variables {
    associate_web_acl = true
  }

  assert {
    condition     = one(aws_wafv2_web_acl_association.this[*].web_acl_arn) == var.web_acl_arn
    error_message = "The load balancer should be associated with the requested web ACL."
  }
}

run "disabled_load_balancer" {
  command = plan

  variables {
    create            = false
    associate_web_acl = true
  }

  assert {
    condition     = length(aws_lb.this) == 0 && length(aws_wafv2_web_acl_association.this) == 0
    error_message = "Disabling the load balancer should also skip the web ACL association."
  }
}
