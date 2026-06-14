variable "aws_region" {
    type = string
    description = "The region to deploy the resources"
}

variable "project_prefix" {
    type = string
    description = "The prefix for the project"
}

variable "bot_execution_role" {
    type = string
    description = "The role that will be assumed by the bot"
}