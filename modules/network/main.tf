locals {
  # Numéros de sous-réseau /24 dans le /16 : 1,2 publics ; 11,12 app ; 21,22 DB.
  # Avec 10.20.0.0/16 on obtient exactement le plan d'adressage du cahier des charges.
  az_index = { for idx, az in var.availability_zones : az => idx }

  subnets = merge(
    { for az, i in local.az_index : "public-${az}" => { tier = "public", az = az, netnum = 1 + i } },
    { for az, i in local.az_index : "app-${az}" => { tier = "app", az = az, netnum = 11 + i } },
    { for az, i in local.az_index : "db-${az}" => { tier = "db", az = az, netnum = 21 + i } },
  )

  # Zones qui reçoivent une NAT Gateway.
  nat_azs = var.nat_gateway_mode == "one_per_az" ? var.availability_zones : [var.availability_zones[0]]
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.tags, { Name = "${var.name_prefix}-vpc" })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, { Name = "${var.name_prefix}-igw" })
}

resource "aws_subnet" "this" {
  for_each = local.subnets

  vpc_id                  = aws_vpc.this.id
  availability_zone       = each.value.az
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, each.value.netnum)
  map_public_ip_on_launch = false

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-subnet-${each.key}"
    Tier = each.value.tier
  })
}

# ---------- Sortie contrôlée : NAT Gateway(s) ----------
resource "aws_eip" "nat" {
  for_each = toset(local.nat_azs)

  domain = "vpc"
  tags   = merge(var.tags, { Name = "${var.name_prefix}-eip-nat-${each.key}" })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "this" {
  for_each = toset(local.nat_azs)

  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = aws_subnet.this["public-${each.key}"].id

  tags = merge(var.tags, { Name = "${var.name_prefix}-nat-${each.key}" })
}

# ---------- Routage ----------
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-rt-public" })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

# Une table par zone pour la couche applicative : chaque zone sort par "sa" NAT
# (ou par la NAT unique en mode 'single').
resource "aws_route_table" "app" {
  for_each = local.az_index

  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-rt-app-${each.key}" })
}

resource "aws_route" "app_nat" {
  for_each = local.az_index

  route_table_id         = aws_route_table.app[each.key].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this[contains(local.nat_azs, each.key) ? each.key : local.nat_azs[0]].id
}

# La couche DB n'a aucune route vers Internet (ni IGW, ni NAT).
resource "aws_route_table" "db" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-rt-db" })
}

resource "aws_route_table_association" "this" {
  for_each = local.subnets

  subnet_id = aws_subnet.this[each.key].id
  route_table_id = (
    each.value.tier == "public" ? aws_route_table.public.id :
    each.value.tier == "app" ? aws_route_table.app[each.value.az].id :
    aws_route_table.db.id
  )
}

# Endpoint passerelle S3 (gratuit) : le trafic vers S3 (dépôts AL2023, logs) ne passe pas par la NAT.
data "aws_region" "current" {}

resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${data.aws_region.current.name}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [for rt in aws_route_table.app : rt.id]

  tags = merge(var.tags, { Name = "${var.name_prefix}-vpce-s3" })
}
