#!/usr/bin/env python3
 
import boto3
from botocore.exceptions import ClientError
 
 
def get_s3_client():
    try:
        s3 = boto3.client("s3")
        return s3
    except ClientError:
        print("Not able to connect to S3")
        return None
 
def list_bucket_names(s3):
    names = []
    try:
        response = s3.list_buckets()
        for bucket in response["Buckets"]:
            names.append(bucket["Name"])
        return names
    except ClientError:
        print("No buckets are available")

 
def is_bucket_encrypted(s3, bucket_name):
    try:
        response = s3.get_bucket_encryption(Bucket=bucket_name)
        return "ENCRYPTED"
    except ClientError as e:
        error_code = e.response["Error"]["Code"]
        if error_code == "ServerSideEncryptionConfigurationNotFoundError":
            return "UNENCRYPTED"
        else:
            return "UNKNOWN"
 
 
def audit_all_buckets(s3):
    names = list_bucket_names(s3)
    results = []
    for name in names:
        status = is_bucket_encrypted(s3, name)
        results.append((name, status))
    return results
   
 
def print_report(results):
    unencrypted_count = 0
    for name, status in results:
        print(f"{status:12}-> {name}")
        if status == "UNENCRYPTED":
            unencrypted_count += 1
    print(f"\n{unencrypted_count} of {len(results)} buckets are not encrypted.")

 
def main():
    s3 = get_s3_client()
    results = audit_all_buckets(s3)
    print_report(results)
 
 
if __name__ == "__main__":
    main()
