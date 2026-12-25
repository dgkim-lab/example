#!/usr/bin/env bash

usage() {
  printf 'Usage:\n  %s                                  Pick resources with fzf\n  %s SUBNET_ID SECURITY_GROUP_ID RSA_KEY_PAIR_NAME\n' "$0" "$0"
}

pick() {
  local prompt=$1 header=$2 rows=$3
  if [[ -z $rows ]]; then
    printf 'No results for %s.\n' "$prompt" >&2
    return 1
  fi
  FZF_DEFAULT_OPTS= FZF_DEFAULT_OPTS_FILE= fzf --height=50% --layout=reverse --border \
    --prompt="$prompt > " --header="$header" --no-multi <<< "$rows"
}

launch_windows() {
  local subnet_id=$1 security_group_id=$2 key_name=$3
  aws ec2 run-instances \
    --image-id 'resolve:ssm:/aws/service/ami-windows-latest/Windows_Server-2022-English-Full-Base' \
    --instance-type t3.medium \
    --count 1 \
    --subnet-id "$subnet_id" \
    --security-group-ids "$security_group_id" \
    --associate-public-ip-address \
    --key-name "$key_name" \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=temp-windows}]' \
    --query 'Instances[0].InstanceId' --output text
}

show_connection_details() {
  local instance_id=$1 public_ip
  printf 'Instance ID: %s\n' "$instance_id"
  aws ec2 wait instance-running --instance-ids "$instance_id" || return

  public_ip=$(aws ec2 describe-instances --instance-ids "$instance_id" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' --output text) || return
  printf 'RDP address: %s\n' "$public_ip"
}

launch_interactive() {
  if ! command -v fzf >/dev/null 2>&1; then
    printf 'Install fzf for interactive mode (for example, sudo apt install fzf).\n' >&2
    usage >&2
    return 2
  fi

  local script_dir
  script_dir=$(dirname -- "${BASH_SOURCE[0]}") || return

  local subnets groups keys subnet group key_name subnet_id vpc_id security_group_id
  subnets=$("$script_dir/ec2-list-subnets.sh") || return
  subnet=$(pick 'Subnet' 'Choose a public subnet  |  ID · VPC · AZ · CIDR · Name' "$subnets") || return
  IFS=$'\t' read -r subnet_id vpc_id _ <<< "$subnet"

  groups=$("$script_dir/ec2-list-security-groups.sh" "$vpc_id") || return
  group=$(pick 'Security group' 'Choose a group that allows RDP  |  ID · Name · Description' "$groups") || return
  IFS=$'\t' read -r security_group_id _ <<< "$group"

  keys=$("$script_dir/ec2-list-rsa-keys.sh") || return
  key_name=$(pick 'RSA key pair' 'Choose a key pair whose private key you have' "$keys") || return
  launch_windows "$subnet_id" "$security_group_id" "$key_name"
}

main() {
  local instance_id
  case $#:${1:-} in
    1:-h|1:--help)
      usage
      return
      ;;
    0:)
      instance_id=$(launch_interactive) || return
      ;;
    3:*)
      instance_id=$(launch_windows "$@") || return
      ;;
    *)
      usage >&2
      return 2
      ;;
  esac

  show_connection_details "$instance_id"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  set -euo pipefail
  main "$@"
fi
