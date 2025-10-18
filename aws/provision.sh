#!/usr/bin/env bash
set -euo pipefail

# Configuration (override via environment variables)
: "${AWS_REGION:=us-east-1}"
: "${INSTANCE_TYPE:=t2.micro}"
: "${KEY_NAME:=ttt-key-$(date +%s)}"
: "${SECURITY_GROUP_NAME:=ttt-sg-$(date +%s)}"
: "${TAG_NAME:=tictactoe-web}"
: "${USER_DATA_FILE:=/workspace/aws/user-data-k3s.sh}"

# Validate dependencies and credentials
if ! command -v aws >/dev/null 2>&1; then
  echo "Error: aws CLI not found. Install AWS CLI and set credentials." >&2
  exit 1
fi

aws sts get-caller-identity >/dev/null 2>&1 || { echo "Error: AWS credentials not configured (aws sts get-caller-identity failed)." >&2; exit 1; }

# Get default VPC ID
VPC_ID=$(aws ec2 describe-vpcs \
  --region "$AWS_REGION" \
  --filters Name=isDefault,Values=true \
  --query 'Vpcs[0].VpcId' --output text)
if [[ -z "$VPC_ID" || "$VPC_ID" == "None" ]]; then
  echo "Error: Could not find default VPC in region $AWS_REGION" >&2
  exit 1
fi

echo "Using VPC: $VPC_ID"

# Create security group
SG_ID=$(aws ec2 create-security-group \
  --region "$AWS_REGION" \
  --group-name "$SECURITY_GROUP_NAME" \
  --description "Security group for TicTacToe web app" \
  --vpc-id "$VPC_ID" \
  --query 'GroupId' --output text)

echo "Created security group: $SG_ID"

# Determine application port based on user-data flavor (k3s uses NodePort 30080)
APP_PORT=80
if [[ "$USER_DATA_FILE" == *"user-data-k3s.sh"* ]]; then
  APP_PORT=30080
fi

# Authorize inbound APP_PORT and SSH (22)
aws ec2 authorize-security-group-ingress --region "$AWS_REGION" --group-id "$SG_ID" --ip-permissions \
  IpProtocol=tcp,FromPort=$APP_PORT,ToPort=$APP_PORT,IpRanges='[{CidrIp=0.0.0.0/0,Description="App"}]' \
  IpProtocol=tcp,FromPort=22,ToPort=22,IpRanges='[{CidrIp=0.0.0.0/0,Description="SSH"}]'

echo "Authorized inbound ports $APP_PORT and 22 on $SG_ID"

# Create key pair and save locally (~/.ssh)
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
KEY_PATH="$HOME/.ssh/${KEY_NAME}.pem"
aws ec2 create-key-pair --region "$AWS_REGION" --key-name "$KEY_NAME" \
  --query 'KeyMaterial' --output text > "$KEY_PATH"
chmod 600 "$KEY_PATH"
echo "Created key pair: $KEY_NAME at $KEY_PATH"

# Find latest Ubuntu 24.04 LTS (Noble) AMD64 HVM EBS image from Canonical
AMI_ID=$(aws ec2 describe-images --region "$AWS_REGION" \
  --owners 099720109477 \
  --filters \
    Name=name,Values='ubuntu/images/hvm-ssd/ubuntu-noble-24.04-amd64-server-*' \
    Name=architecture,Values=x86_64 \
    Name=virtualization-type,Values=hvm \
    Name=root-device-type,Values=ebs \
  --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' --output text)

if [[ -z "$AMI_ID" || "$AMI_ID" == "None" ]]; then
  echo "Error: Could not find Ubuntu 24.04 LTS AMI in $AWS_REGION" >&2
  exit 1
fi

echo "Using AMI: $AMI_ID"

# Launch instance
INSTANCE_ID=$(aws ec2 run-instances --region "$AWS_REGION" \
  --image-id "$AMI_ID" \
  --instance-type "$INSTANCE_TYPE" \
  --key-name "$KEY_NAME" \
  --security-group-ids "$SG_ID" \
  --user-data "file://${USER_DATA_FILE}" \
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=${TAG_NAME}}]" \
  --count 1 \
  --query 'Instances[0].InstanceId' --output text)

if [[ -z "$INSTANCE_ID" || "$INSTANCE_ID" == "None" ]]; then
  echo "Error: Failed to obtain InstanceId from run-instances" >&2
  exit 1
fi

echo "Launched instance: $INSTANCE_ID"

# Wait until instance is reachable and passed status checks
aws ec2 wait instance-status-ok --region "$AWS_REGION" --instance-ids "$INSTANCE_ID"

echo "Instance is healthy. Fetching public IP..."
PUBLIC_IP=$(aws ec2 describe-instances --region "$AWS_REGION" --instance-ids "$INSTANCE_ID" --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)

# Output endpoint
echo "APP_ENDPOINT=http://${PUBLIC_IP}:${APP_PORT}"

# Optional: quick check
if command -v curl >/dev/null 2>&1; then
  echo "HTTP_CHECK=$(curl -s -o /dev/null -w '%{http_code}' "http://${PUBLIC_IP}:${APP_PORT}")"
fi
