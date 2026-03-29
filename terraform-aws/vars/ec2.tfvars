# EC2 Instance Variables
region         = "eu-west-2"
ami_id         = "ami-05758687c89d873e3"
instance_type  = "t4g.micro"
key_name       = "morgan-demo"
instance_count = 2
volume-size = 20

# VPC id
vpc_id = "vpc-01e4fc57cba51b49f"
subnet_ids = [
  "subnet-0613b3487ffbf70cd",
  "subnet-054318119b71cfacf"
]

# Ec2 Tags
name        = "morgan-demo"
owner       = "morgan-young"
environment = "dev"
cost_center = "morgan-young"
application = "monitoring"

# CIDR Ingress Variables
create_ingress_cidr        = true
ingress_cidr_from_port     = [22, 80, 443, 5000, 9090, 9100, 9093, 3000]  # List of from ports
ingress_cidr_to_port       = [22, 80, 443, 5000, 9090, 9100, 9093, 3000]  # List of to ports
ingress_cidr_protocol      = ["tcp", "tcp", "tcp", "tcp", "tcp", "tcp", "tcp", "tcp"]        # Protocol for all rules (you can add more if needed)
ingress_cidr_block         = ["0.0.0.0/0", "0.0.0.0/0", "0.0.0.0/0", "0.0.0.0/0", "0.0.0.0/0", "0.0.0.0/0", "0.0.0.0/0", "0.0.0.0/0"]
ingress_cidr_description   = ["SSH", "HTTP", "HTTPS", "Flask Demo", "Prometheus", "Node-exporter", "Alert manager", "Grafana"]

# CIDR Egress Variables
create_egress_cidr    = true
egress_cidr_from_port = [0]
egress_cidr_to_port   = [0]
egress_cidr_protocol  = ["-1"]
egress_cidr_block     = ["0.0.0.0/0"]

# Optional Application Load Balancer variables (set create_alb=true to enable)
create_alb      = true
alb_internal    = false
alb_target_port = 5000

# ALB requires at least two public subnets in different AZs
alb_subnet_ids = [
  "subnet-0613b3487ffbf70cd",
  "subnet-054318119b71cfacf"
]

