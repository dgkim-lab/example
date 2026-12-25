#!/usr/bin/env bash
# Columns: security group ID, name, description.
if [[ $# -gt 1 ]]; then
  printf 'Usage: %s [VPC_ID]\n' "$0" >&2
  exit 2
fi

filters=()
if [[ $# -eq 1 ]]; then
  filters=(--filters "Name=vpc-id,Values=$1")
fi

exec aws ec2 describe-security-groups "${filters[@]}" \
  --query 'SecurityGroups[].[GroupId,GroupName,Description]' --output text
