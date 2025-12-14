locals {
    tags = {
        owner       = "maksym.linnik@nixs.com"
        duedate     = "31.12.2025"
        project     = "base-skillup"
        environment =  var.environemnt
        managed_by  = "terraform"
    }
}