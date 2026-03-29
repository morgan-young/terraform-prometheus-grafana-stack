provider "aws" {
  region = var.region
}

module "ec2" {
  source             = "../modules/ec2"
  region             = var.region
  ami_id             = var.ami_id
  instance_type      = var.instance_type
  key_name           = var.key_name
  instance_count     = var.instance_count
  subnet_ids         = var.subnet_ids
  name               = var.name
  environment        = var.environment
  owner              = var.owner
  cost_center        = var.cost_center
  application        = var.application
  security_group_ids = module.security-group.security_group_ids
  volume-size        = var.volume-size
}

module "security-group" {
  source      = "../modules/security-group"
  region      = var.region
  tags        = var.tags
  name        = var.name
  environment = var.environment
  owner       = var.owner
  cost_center = var.cost_center
  application = var.application
  vpc_id      = var.vpc_id

  ingress_cidr_from_port   = var.ingress_cidr_from_port
  ingress_cidr_to_port     = var.ingress_cidr_to_port
  ingress_cidr_protocol    = var.ingress_cidr_protocol
  ingress_cidr_block       = var.ingress_cidr_block
  ingress_cidr_description = var.ingress_cidr_description
  create_ingress_cidr      = var.create_ingress_cidr

  egress_cidr_from_port = var.egress_cidr_from_port
  egress_cidr_to_port   = var.egress_cidr_to_port
  egress_cidr_protocol  = var.egress_cidr_protocol
  egress_cidr_block     = var.egress_cidr_block
  create_egress_cidr    = var.create_egress_cidr

}

resource "aws_security_group" "alb_sg" {
  count       = var.create_alb ? 1 : 0
  name        = "${var.environment}-${var.application}-alb"
  description = "Security Group for ALB"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTP from internet"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    {
      Name        = "${var.environment}-${var.application}-alb"
      Environment = var.environment
      Owner       = var.owner
      CostCenter  = var.cost_center
      Application = var.application
    },
    var.tags
  )
}

resource "aws_lb" "app_alb" {
  count              = var.create_alb ? 1 : 0
  name               = "${var.environment}-${var.application}-alb"
  internal           = var.alb_internal
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg[0].id]
  subnets            = var.alb_subnet_ids

  tags = merge(
    {
      Name        = "${var.environment}-${var.application}-alb"
      Environment = var.environment
      Owner       = var.owner
      CostCenter  = var.cost_center
      Application = var.application
    },
    var.tags
  )
}

resource "aws_lb_target_group" "app_tg" {
  count       = var.create_alb ? 1 : 0
  name        = "${var.environment}-${var.application}-tg"
  port        = var.alb_target_port
  protocol    = "HTTP"
  target_type = "instance"
  vpc_id      = var.vpc_id

  health_check {
    path                = "/health"
    matcher             = "200-399"
    healthy_threshold   = 2
    unhealthy_threshold = 2
    interval            = 30
    timeout             = 5
    protocol            = "HTTP"
  }

  tags = merge(
    {
      Name        = "${var.environment}-${var.application}-tg"
      Environment = var.environment
      Owner       = var.owner
      CostCenter  = var.cost_center
      Application = var.application
    },
    var.tags
  )
}

resource "aws_lb_target_group_attachment" "app_tg_attachments" {
  count = var.create_alb ? var.instance_count : 0

  target_group_arn = aws_lb_target_group.app_tg[0].arn
  target_id        = module.ec2.instance_ids[count.index]
  port             = var.alb_target_port
}

resource "aws_lb_listener" "http" {
  count             = var.create_alb ? 1 : 0
  load_balancer_arn = aws_lb.app_alb[0].arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_tg[0].arn
  }
}

resource "aws_security_group_rule" "ec2_from_alb" {
  count                    = var.create_alb ? 1 : 0
  type                     = "ingress"
  from_port                = var.alb_target_port
  to_port                  = var.alb_target_port
  protocol                 = "tcp"
  security_group_id        = module.security-group.security_group_ids[0]
  source_security_group_id = aws_security_group.alb_sg[0].id
  description              = "Allow ALB to reach app port on EC2"
}
