locals {
  tags = {
    owner       = "smalr@roehampton.ac.uk"
    duedate     = "21.01.2026"
    project     = "coursework-2"
    environment = var.environment
    managed_by  = "terraform"
  }
}

//tags used to understand what is deployed and who is responsible for it. we can add other variables here