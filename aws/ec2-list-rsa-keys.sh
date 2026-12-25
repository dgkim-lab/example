#!/usr/bin/env bash
# One key pair name per line.
exec aws ec2 describe-key-pairs \
  --query 'KeyPairs[?KeyType==`rsa`].[KeyName]' --output text
