# Public-facing Application Load Balancer
resource "aws_lb" "public" {
  name               = "${var.project_name}-public-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.public_alb.id]
  subnets            = [for subnet in aws_subnet.public : subnet.id]

  tags = {
    Name = "${var.project_name}-public-alb"
  }
}

# Frontend target groups: public and private entry points
resource "aws_lb_target_group" "frontend_public" {
  name        = "${var.project_name}-fe-public"
  port        = 8080
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = aws_vpc.main.id

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200-399"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

resource "aws_lb_target_group" "frontend_internal" {
  name        = "${var.project_name}-fe-internal"
  port        = 8080
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = aws_vpc.main.id

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200-399"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

# Backend target groups: public and private entry points
resource "aws_lb_target_group" "backend_public" {
  name        = "${var.project_name}-be-public"
  port        = 8080
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = aws_vpc.main.id

  health_check {
    enabled             = true
    path                = "/api/health"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

resource "aws_lb_target_group" "backend_internal" {
  name        = "${var.project_name}-be-internal"
  port        = 8080
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = aws_vpc.main.id

  health_check {
    enabled             = true
    path                = "/api/health"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

# Public ALB listener: HTTP
resource "aws_lb_listener" "public_http" {
  load_balancer_arn = aws_lb.public.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.frontend_public.arn
  }
}

# Route API requests to backend ECS tasks
resource "aws_lb_listener_rule" "public_api" {
  listener_arn = aws_lb_listener.public_http.arn
  priority     = 10

  condition {
    path_pattern {
      values = ["/api/*"]
    }
  }

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.backend_public.arn
  }
}

# Private frontend ALB
resource "aws_lb" "frontend_internal" {
  name               = "${var.project_name}-frontend-int"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [aws_security_group.frontend_internal_alb.id]
  subnets            = [for subnet in aws_subnet.private : subnet.id]

  tags = {
    Name = "${var.project_name}-frontend-internal-alb"
  }
}

resource "aws_lb_listener" "frontend_internal" {
  load_balancer_arn = aws_lb.frontend_internal.arn
  port              = 8080
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.frontend_internal.arn
  }
}

# Private backend ALB
resource "aws_lb" "backend_internal" {
  name               = "${var.project_name}-backend-int"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [aws_security_group.backend_internal_alb.id]
  subnets            = [for subnet in aws_subnet.private : subnet.id]

  tags = {
    Name = "${var.project_name}-backend-internal-alb"
  }
}

resource "aws_lb_listener" "backend_internal" {
  load_balancer_arn = aws_lb.backend_internal.arn
  port              = 8080
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.backend_internal.arn
  }
}
