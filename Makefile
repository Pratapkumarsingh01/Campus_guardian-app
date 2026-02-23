.PHONY: help install dev prod build up down logs clean test

help:
	@echo "CampusGuardianX - Makefile Commands"
	@echo ""
	@echo "Development:"
	@echo "  make install     - Install all dependencies"
	@echo "  make dev         - Start development environment"
	@echo "  make prod        - Start production environment"
	@echo "  make build       - Build Docker images"
	@echo "  make up          - Start all services"
	@echo "  make down        - Stop all services"
	@echo "  make logs         - View logs"
	@echo "  make clean       - Clean up containers and volumes"
	@echo "  make test        - Run tests"
	@echo ""
	@echo "Backend:"
	@echo "  make backend-dev  - Run backend in development mode"
	@echo "  make celery       - Run Celery worker"
	@echo ""
	@echo "Frontend:"
	@echo "  make flutter-get  - Get Flutter dependencies"
	@echo "  make flutter-run  - Run Flutter app"

install:
	@echo "Installing dependencies..."
	cd backend && pip install -r requirements.txt
	cd frontend && flutter pub get

dev:
	@echo "Starting development environment..."
	docker-compose -f docker-compose.yml up -d
	@echo "Backend: http://localhost:8000"
	@echo "API Docs: http://localhost:8000/docs"

prod:
	@echo "Starting production environment..."
	docker-compose -f docker-compose.yml up -d --build
	@echo "Backend: http://localhost:8000"

build:
	@echo "Building Docker images..."
	docker-compose build

up:
	@echo "Starting all services..."
	docker-compose up -d

down:
	@echo "Stopping all services..."
	docker-compose down

logs:
	@echo "Viewing logs..."
	docker-compose logs -f

clean:
	@echo "Cleaning up..."
	docker-compose down -v
	docker system prune -f

test:
	@echo "Running tests..."
	cd backend && python -m pytest tests/ -v

backend-dev:
	@echo "Starting backend in development mode..."
	cd backend && uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

celery:
	@echo "Starting Celery worker..."
	cd backend && celery -A app.tasks.celery_worker worker --loglevel=info

flutter-get:
	@echo "Getting Flutter dependencies..."
	cd frontend && flutter pub get

flutter-run:
	@echo "Running Flutter app..."
	cd frontend && flutter run

db-shell:
	@echo "Opening MongoDB shell..."
	docker exec -it campusguardianx_mongodb mongosh

redis-cli:
	@echo "Opening Redis CLI..."
	docker exec -it campusguardianx_redis redis-cli

