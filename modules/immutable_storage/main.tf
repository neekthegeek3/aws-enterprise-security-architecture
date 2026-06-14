resource "aws_s3_bucket" "audit_vault" {
    bucket = "${var.company_name}-${var.project_prefix}-audit-vault"
    object_lock_enabled = "true"
    tags = { Name = "${var.project_prefix}-audit-vault"}
}

resource "aws_s3_bucket_versioning" "audit_vault_versioning" {
    bucket = aws_s3_bucket.audit_vault.id
    versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket_object_lock_configuration" "audit_vault_lock" {
    bucket = aws_s3_bucket.audit_vault.id
    
    rule {
        default_retention {
            mode = "COMPLIANCE"
            days = 90
        }
    }
}