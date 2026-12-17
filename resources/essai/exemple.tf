variable "nom" {
  type    = string
  default = "essai"
}

output "nom" {
  value = var.nom
}
