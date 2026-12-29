# Architecture

![Architecture](screenshots/architecture.png)

## Design decisions

- CloudFront gives HTTPS without a custom domain. Traffic from CloudFront to the load balancer is HTTP.
- The load balancer accepts traffic only from CloudFront; EC2 only from the load balancer; RDS only from EC2.
- No NAT Gateway, to save cost. EC2 sits in a public subnet for outbound access.
- Terraform state is in a versioned, private S3 bucket with lock files.
- Database settings are stored in SSM Parameter Store as SecureString.
- GitHub Actions uses OIDC, so no AWS keys are stored in GitHub.
- The CloudWatch agent reports memory and disk use.
