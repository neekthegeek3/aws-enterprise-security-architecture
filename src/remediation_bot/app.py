import boto3
import botocore
import json
import os

# Function takes event and determines if it needs to be removed by the bot
def lambda_handler(event, context):
    allowed_ports = event["detail"]["requestParameters"]["ipPermissions"]["items"] # 
    group_id = event["detail"]["requestParameters"]["groupId"]
    region = event["region"]
    ec2_client = boto3.client('ec2', region_name=region)

    # Loop through each port and check if it's a problem port
    for Items in allowed_ports:
        All_Cidrs = [y.get('cidrIp', None) for y in Items.get('ipRanges', {}).get('items', [])]
        All_Cidrs += [z.get('cidrIpv6', None) for z in Items.get('ipv6Ranges', {}).get('items', [])]
        From_Port = Items.get('fromPort')
        To_Port = Items.get('toPort')
        # Second List Comprehension for IPv6 CIDRs if needed in the future: [z.get('cidrIpv6', None) for z in Items.get('ipv6Ranges', {}).get('items', [])]
        # If the protocol is ALL (-1) or if port 22 is included in the range
        if ((Items['ipProtocol'] == "-1") or (From_Port is not None and To_Port is not None and From_Port <= 22 <= To_Port)):
            if '0.0.0.0/0' in All_Cidrs or "::/0" in All_Cidrs:
                # Assign a variable in Pascal Case to satisfy JSON requirements
                Ip_List = [{'CidrIp': x.get('cidrIp', None)} for x in Items.get('ipRanges', {}).get('items', []) if x.get('cidrIp', None) == '0.0.0.0/0']
                Ipv6_List = [{'CidrIpv6': y.get('cidrIpv6', None)} for y in Items.get('ipv6Ranges', {}).get('items', []) if y.get('cidrIpv6', None) == '::/0']
                """
                # This can all be cleaned as well
                print(f"DRY RUN - Would revoke rule on {group_id}:")
                print(f"Protocol: {Items['ipProtocol']}, Ports: {Items['fromPort']}-{Items['toPort']}")
                print(f"IPs to block {Ip_List}")
                """
                #  Revoke the ingress security group rules that are not secure enough
                try:
                    ec2_client.revoke_security_group_ingress(
                        GroupId=group_id,
                        IpPermissions=[{
                            'IpProtocol': Items['ipProtocol'],
                            'FromPort': Items.get('fromPort', None),
                            'ToPort': Items.get('toPort', None),
                            'IpRanges': Ip_List,
                            'Ipv6Ranges': Ipv6_List
                        }]
                    )
                except botocore.exceptions.ClientError as e:
                    error_code = e.response['Error']['Code']
                    print(f"{error_code}: {e}")
                    if 'InvalidPermission.NotFound' in error_code:
                        pass
                    else:
                        raise e

# Clean this up later

if __name__ == "__main__":
    mock_event = {
        "region": "us-east-1",
        "detail": {
            "requestParameters": {
                "groupId": "sg-0123456789abcdef0",
                "ipPermissions": {
                    "items": [{
                        "fromPort": 12,
                        "toPort": 121,
                        "ipProtocol": 'tcp',
                        "ipRanges": {
                            "items": [{"cidrIp": "10.0.0.0/16"}]
                        }
                    }]
                }
            }
        }
    }

print("Starting local integration test...")
try:
    lambda_handler(mock_event, None)
    print("Test completed successfully!")
except Exception as e:
    print(f"Test failed with error: {e}")

# lambda_handler(mock_event, "")

# Clean this up later
""" EventBridge Example Event
{
    "version": "0",
    "detail-type": "AWS API Call via CloudTrail",
    "source": "aws.ec2",
    "region": "us-east-1",
    "detail": {
        "eventSource": "ec2.amazonaws.com",
        "eventName": "AuthorizeSecurityGroupIngress",
        "requestParameters": {
            "groupId": "sg-0123456789abcdef0",
            "ipPermissions": {
                "items": [
                    {
                        "fromPort": 22,
                        "toPort": 22,
                        "ipProtocol": "tcp"
                    }
                ]
            }
        }
    }
}
"""