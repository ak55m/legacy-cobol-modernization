#!/bin/bash

# Local Development Script for COBOL-to-Kubernetes Demo
# Runs the application locally using Docker Compose

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_status() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

echo -e "${BLUE}🏠 Running COBOL Demo Locally${NC}"
echo "============================"

# Create docker-compose.yml for local development
create_docker_compose() {
    cat > docker-compose.yml << 'EOF'
version: '3.8'

services:
  cobol-api:
    image: cobol-api:latest
    ports:
      - "3000:3000"
    environment:
      - NODE_ENV=development
      - LOG_LEVEL=debug
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:3000/health"]
      interval: 30s
      timeout: 10s
      retries: 3
    restart: unless-stopped

  # Optional: Run COBOL service separately (for testing)
  cobol-service:
    image: cobol-interest-calc:latest
    command: ["tail", "-f", "/dev/null"]  # Keep container running
    restart: unless-stopped

networks:
  default:
    name: cobol-local-network
EOF
    print_status "Docker Compose configuration created"
}

# Check if images exist
check_images() {
    echo -e "${BLUE}🔍 Checking Docker images...${NC}"
    
    if ! docker image inspect cobol-api:latest &> /dev/null; then
        print_error "cobol-api:latest image not found. Run ./scripts/build.sh first"
        exit 1
    fi
    
    if ! docker image inspect cobol-interest-calc:latest &> /dev/null; then
        print_error "cobol-interest-calc:latest image not found. Run ./scripts/build.sh first"
        exit 1
    fi
    
    print_status "Docker images found"
}

# Start services
start_services() {
    echo -e "${BLUE}🚀 Starting services...${NC}"
    
    docker-compose up -d
    
    # Wait for API to be ready
    echo "Waiting for API to be ready..."
    for i in {1..30}; do
        if curl -s http://localhost:3000/health &> /dev/null; then
            break
        fi
        sleep 2
        echo -n "."
    done
    echo ""
    
    if curl -s http://localhost:3000/health | grep -q "healthy"; then
        print_status "API is ready at http://localhost:3000"
    else
        print_error "API failed to start properly"
        docker-compose logs cobol-api
        exit 1
    fi
}

# Run tests
run_tests() {
    echo -e "${BLUE}🧪 Running local tests...${NC}"
    
    echo "Testing health endpoint..."
    curl -s http://localhost:3000/health | jq .
    
    echo -e "\nTesting simple interest calculation..."
    curl -s -X POST http://localhost:3000/calculate-interest \
        -H "Content-Type: application/json" \
        -d '{
            "principal": 1000,
            "rate": 5.0,
            "years": 3,
            "type": "simple"
        }' | jq .
    
    echo -e "\nTesting compound interest calculation..."
    curl -s -X POST http://localhost:3000/calculate-interest \
        -H "Content-Type: application/json" \
        -d '{
            "principal": 5000,
            "rate": 4.25,
            "years": 10,
            "type": "compound",
            "compoundFrequency": 12
        }' | jq .
    
    print_status "Tests completed"
}

# Show access information
show_access_info() {
    echo -e "${BLUE}🔗 Access Information${NC}"
    echo "==================="
    echo "🌐 API Endpoints:"
    echo "   Main API: http://localhost:3000"
    echo "   Health Check: http://localhost:3000/health"
    echo "   API Documentation: http://localhost:3000/api-docs"
    echo ""
    echo "🧪 Quick Tests:"
    echo "   curl http://localhost:3000/health"
    echo "   curl 'http://localhost:3000/calculate-interest?principal=1000&rate=5&years=3&type=simple'"
    echo ""
    echo "📊 Monitoring:"
    echo "   docker-compose logs -f cobol-api"
    echo "   docker-compose ps"
    echo ""
    echo "🛑 Stop Services:"
    echo "   docker-compose down"
}

# Stop services
stop_services() {
    echo -e "${BLUE}🛑 Stopping services...${NC}"
    docker-compose down
    print_status "Services stopped"
}

# Cleanup
cleanup() {
    echo -e "${BLUE}🧹 Cleaning up...${NC}"
    docker-compose down -v
    rm -f docker-compose.yml
    print_status "Cleanup completed"
}

# Main execution
main() {
    check_images
    create_docker_compose
    start_services
    run_tests
    show_access_info
    
    echo ""
    echo -e "${GREEN}🎉 Local environment is ready!${NC}"
    echo "Press Ctrl+C to stop services, or run: docker-compose down"
}

# Handle script arguments
case "${1:-}" in
    --stop)
        stop_services
        exit 0
        ;;
    --cleanup)
        cleanup
        exit 0
        ;;
    --help|-h)
        echo "Usage: $0 [options]"
        echo ""
        echo "Options:"
        echo "  --stop       Stop running services"
        echo "  --cleanup    Stop services and cleanup"
        echo "  --help       Show this help message"
        echo ""
        echo "Examples:"
        echo "  $0           # Start local development environment"
        echo "  $0 --stop    # Stop services"
        echo "  $0 --cleanup # Stop and cleanup"
        exit 0
        ;;
    *)
        main
        ;;
esac
