#!/bin/bash

set -eo pipefail

EC2_INSTANCE_ID="${1:-}"
EC2_ACCOUNT_USER="${2:-}"
EC2_KEY_LOCATION="${3:-}"

if [[ -z "$EC2_INSTANCE_ID" ]] || [[ -z "$EC2_ACCOUNT_USER" ]] || [[ -z "$EC2_KEY_LOCATION" ]]; then
    echo "Usage: $0 EC2_INSTANCE_ID EC2_ACCOUNT_USER EC2_KEY_LOCATION [VOLUME_SIZE_GB]" >&2
    exit 1
fi

VOLUME_SIZE="${4:-50}"

if ! command -v aws &> /dev/null; then
    echo "Error: AWS CLI is not installed or not in PATH" >&2
    exit 1
fi

if ! command -v jq &> /dev/null; then
    echo "Error: jq is not installed or not in PATH" >&2
    exit 1
fi

if [[ ! -f "$EC2_KEY_LOCATION" ]]; then
    echo "Error: Key file '$EC2_KEY_LOCATION' not found" >&2
    exit 1
fi

# Retrieve information about the instance volumes
EC2_INSTANCE_INFO=$(aws ec2 describe-instances --instance-id "$EC2_INSTANCE_ID")
EC2_VOLUME_ID=$(echo "$EC2_INSTANCE_INFO" | jq -r '.Reservations[0].Instances[0].BlockDeviceMappings[0].Ebs.VolumeId')
EC2_INSTANCE_DNS_NAME=$(echo "$EC2_INSTANCE_INFO" | jq -r '.Reservations[0].Instances[0].PublicDnsName')

if [[ -z "$EC2_VOLUME_ID" ]] || [[ "$EC2_VOLUME_ID" == "null" ]]; then
    echo "Error: Could not retrieve volume ID for instance $EC2_INSTANCE_ID" >&2
    exit 1
fi

if [[ -z "$EC2_INSTANCE_DNS_NAME" ]] || [[ "$EC2_INSTANCE_DNS_NAME" == "null" ]]; then
    echo "Error: Could not retrieve DNS name for instance $EC2_INSTANCE_ID" >&2
    exit 1
fi

echo "Instance: $EC2_INSTANCE_ID"
echo "Volume: $EC2_VOLUME_ID"
echo "New size: ${VOLUME_SIZE}GB"
echo ""
read -p "Are you sure you want to expand the volume? (y/N) " -n 1 -r
echo ""

if [[ ! "$REPLY" =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 0
fi

aws ec2 modify-volume --size "$VOLUME_SIZE" --volume-id "$EC2_VOLUME_ID"

EC2_INSTANCE_CONNECTION="$EC2_ACCOUNT_USER@$EC2_INSTANCE_DNS_NAME"

echo ""
echo "Waiting for volume modification to complete..."
aws ec2 wait volume-available --volume-ids "$EC2_VOLUME_ID"

echo ""
read -p "Volume modification complete. Connect to instance and expand filesystem? (y/N) " -n 1 -r
echo ""

if [[ ! "$REPLY" =~ ^[Yy]$ ]]; then
    echo "Skipping filesystem expansion. You can run manually:"
    echo "  ssh -i $EC2_KEY_LOCATION $EC2_INSTANCE_CONNECTION"
    echo "  sudo growpart /dev/xvda 1"
    echo "  sudo xfs_growfs /dev/xvda1"
    exit 0
fi

# Access the instance and expand the disk to comply to the new size
ssh -i "$EC2_KEY_LOCATION" "$EC2_INSTANCE_CONNECTION" "sudo file -s /dev/xvd* && lsblk && sudo growpart /dev/xvda 1 && sudo xfs_growfs /dev/xvda1"
