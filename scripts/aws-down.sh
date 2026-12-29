#!/usr/bin/env bash
# Destroys everything created by aws-up.sh. The database data is deleted.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/aws-common.sh"

terraform init -backend-config="bucket=$BUCKET"
terraform destroy

aws iam delete-role-policy --role-name github-deploy --policy-name deploy 2>/dev/null || true
aws iam delete-role --role-name github-deploy 2>/dev/null || true

# A versioned bucket must be emptied before it can be deleted.
for kind in Versions DeleteMarkers; do
  aws s3api list-object-versions --bucket "$BUCKET" \
    --query "$kind[].[Key,VersionId]" --output text |
    while read -r key version; do
      [[ "$key" == "None" || -z "$key" ]] && continue
      aws s3api delete-object --bucket "$BUCKET" --key "$key" --version-id "$version" >/dev/null
    done
done
aws s3api delete-bucket --bucket "$BUCKET"
echo "Done. Set AWS_DEPLOY_ENABLED to false in GitHub."
