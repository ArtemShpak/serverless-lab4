terraform {
  required_version = ">= 1.10.0" # 
  backend "s3" {
    bucket       = "tf-state-lab4-shpak-artem-23"
    key          = "envs/dev/terraform.tfstate"
    region       = "eu-central-1"
    encrypt      = true
    use_lockfile = true 
  }
}