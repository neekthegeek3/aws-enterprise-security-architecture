#!/usr/bin/env python3
"""
S3 Encryption Auditor  ---  GUIDED SKELETON (fill in the TODOs)
----------------------------------------------------------------
Goal: list every S3 bucket in your account and report whether each one has
default encryption turned on. Print a clean summary at the end.
 
This is a *skeleton*. The structure and hints are here; the logic is yours.
Work top to bottom. Run it often -- after almost every TODO -- so you catch
mistakes early instead of at the end.
 
Run it with:   python s3_encryption_audit.py
You'll need AWS credentials configured (aws configure) and boto3 installed
(pip install boto3). Read-only -- this script changes nothing in your account.
 
When you get stuck, DON'T look up the full answer. Look up ONE method in the
boto3 docs, then come back and try. The docs you want:
  https://boto3.amazonaws.com/v1/documentation/api/latest/reference/services/s3.html
"""
 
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


 
# ---------------------------------------------------------------------------
# WHEN IT WORKS -- stretch goals, in rough order of difficulty. Each one is a
# real resume bullet, not busywork:
#
#   1. Add a --region flag so you can audit one region at a time.
#   2. Handle pagination. list_buckets() returns all buckets at once, but most
#      AWS "list" calls DON'T -- they page. Learn boto3 "paginators" now on an
#      easy example so the concept is yours before you hit it on a hard one.
#   3. Also flag buckets that allow public access (look up
#      get_public_access_block) -- now you've got a mini security auditor.
#   4. Write the results to a CSV instead of just printing. This is the jump
#      from "script" to "tool someone else can use."
#   5. Turn the whole thing into a function an AWS Lambda could call. Now
#      you're one step from the agentic / automated-governance work the
#      consulting project actually wants.
# ---------------------------------------------------------------------------
 