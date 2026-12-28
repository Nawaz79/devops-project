# Troubleshooting

## EC2 is not online in Systems Manager
- Confirm the instance has an instance profile with `AmazonSSMManagedInstanceCore`.
- Confirm the instance has outbound internet access.
- Check the SSM Agent service on Amazon Linux 2023.

## Application does not start
```bash
docker ps -a
docker compose logs --tail=100
```

## Database health check fails
- Check the `POSTGRES_*` values in SSM Parameter Store.
- Confirm the database container is healthy.
- PostgreSQL initialization scripts run only when the data directory is first created. Existing volumes are not reinitialized automatically.

## GitHub deployment fails
- Confirm the OIDC provider exists.
- Confirm the IAM role trust policy restricts the correct repository and branch.
- Confirm repository variables are correct.
- Check the SSM command invocation output in AWS Systems Manager.
