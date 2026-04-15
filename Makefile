.PHONY: init up down restart logs links health build clean

# First-time setup: generate keys, UUID, WARP, write .env
init:
	@bash scripts/init.sh

# Build and start all containers
up: build
	docker compose up -d
	@echo ""
	@echo "Stack is up! Run 'make health' to verify."

# Build Docker images
build:
	docker compose build

# Stop all containers
down:
	docker compose down

# Restart all containers
restart:
	docker compose restart

# View logs (follow mode)
logs:
	docker compose logs -f

# View XRay logs only
logs-xray:
	docker compose logs -f xray

# View Nginx logs only
logs-nginx:
	docker compose logs -f nginx

# Generate client VLESS links and QR codes
links:
	@bash scripts/generate-client-links.sh

# Generate subscription files (sub URL, setup page, routing rules)
sub:
	@bash scripts/generate-subscription.sh

# Run health check
health:
	@bash scripts/health-check.sh

# Remove everything (containers, images, volumes)
clean:
	docker compose down --rmi all --volumes
	@echo "Cleaned up all containers and images."

# Show status
status:
	@docker compose ps
