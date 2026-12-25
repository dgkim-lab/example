#!/usr/bin/env bash
set -euo pipefail

if [[ $# -gt 1 || ${1:-} == -h || ${1:-} == --help ]]; then
  printf 'Usage: %s [ROLE_AND_PROFILE_NAME]\n' "$0"
  if [[ $# -gt 1 ]]; then exit 2; fi
  exit 0
fi

name=${1:-TempWindowsSSM}
trust_policy='{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}'
export AWS_PAGER=''

aws iam create-role --role-name "$name" \
  --assume-role-policy-document "$trust_policy" >/dev/null
aws iam attach-role-policy --role-name "$name" \
  --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
aws iam create-instance-profile --instance-profile-name "$name" >/dev/null
aws iam add-role-to-instance-profile --instance-profile-name "$name" --role-name "$name"

printf 'Instance profile: %s\n' "$name"
