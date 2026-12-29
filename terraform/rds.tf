resource "aws_subnet" "private" {
  count             = 2
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.20.${11 + count.index}.0/24"
  availability_zone = data.aws_availability_zones.available.names[count.index]
}

resource "aws_db_subnet_group" "app" {
  name       = "${var.project_name}-db"
  subnet_ids = aws_subnet.private[*].id
}

resource "aws_security_group" "db" {
  name        = "${var.project_name}-db-sg"
  description = "PostgreSQL from the application only."
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }
}

resource "random_password" "db" {
  length  = 32
  special = false
}

resource "aws_db_instance" "app" {
  identifier              = "${var.project_name}-db"
  engine                  = "postgres"
  engine_version          = "17"
  instance_class          = "db.t4g.micro"
  allocated_storage       = 20
  storage_type            = "gp3"
  storage_encrypted       = true
  db_name                 = "devopsdb"
  username                = "devopsuser"
  password                = random_password.db.result
  db_subnet_group_name    = aws_db_subnet_group.app.name
  vpc_security_group_ids  = [aws_security_group.db.id]
  publicly_accessible     = false
  backup_retention_period = 1

  # Lab settings so that terraform destroy removes everything.
  skip_final_snapshot = true
  deletion_protection = false
}

resource "aws_ssm_parameter" "db" {
  for_each = toset(["POSTGRES_HOST", "POSTGRES_DB", "POSTGRES_USER", "POSTGRES_PASSWORD"])

  name      = "/${var.project_name}/${var.environment}/${each.key}"
  type      = "SecureString"
  overwrite = true
  value = {
    POSTGRES_HOST     = aws_db_instance.app.address
    POSTGRES_DB       = aws_db_instance.app.db_name
    POSTGRES_USER     = aws_db_instance.app.username
    POSTGRES_PASSWORD = random_password.db.result
  }[each.key]
}
