# Create ECS Cluster
resource "aws_ecs_cluster" "this" {
  name = "ecs-alb-cluster"
}

# Task Definition (use your ECR image)
resource "aws_ecs_task_definition" "app" {
  family                   = "ecs-alb-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = aws_iam_role.ecs_task_execution_role.arn

  container_definitions = jsonencode([
    {
      name      = "ecs-alb-container"
      image     = "471112843532.dkr.ecr.us-east-1.amazonaws.com/ecs-alb:latest"
      essential = true
      portMappings = [
        {
          containerPort = 80
          hostPort      = 80
        }
      ]
    }
  ])
}

# ECS Service (connects to ALB)
resource "aws_ecs_service" "this" {
  name            = "ecs-alb-service"
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.app.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets = [for subnet in aws_subnet.public : subnet.id]

    assign_public_ip = true
    security_groups  = [aws_security_group.ecs_service_sg.id]
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.app_tg.arn
    container_name   = "ecs-alb-container"
    container_port   = 80
  }

  depends_on = [aws_lb_listener.http]
}
