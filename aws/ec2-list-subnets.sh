#!/usr/bin/env bash
# Columns: subnet ID, VPC ID, availability zone, CIDR, name.
exec aws ec2 describe-subnets --filters Name=state,Values=available \
  --query 'Subnets[].[SubnetId,VpcId,AvailabilityZone,CidrBlock,Tags[?Key==`Name`].Value | [0]]' \
  --output text
