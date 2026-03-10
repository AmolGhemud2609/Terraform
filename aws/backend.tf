# Example S3 backend - DO NOT CHECK IN secrets
terraform {
  backend "s3" {
    bucket = "REPLACE_ME"
    key    = "terraform.tfstate"
    region = "us-east-1"
  }
}
