#!/bin/bash

# COBOL-to-Kubernetes Build Script
# Builds COBOL application and creates Docker images

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
PROJECT_NAME="cobol-kubernetes"
COBOL_IMAGE="cobol-interest-calc"
API_IMAGE="cobol-api"
VERSION="${VERSION:-latest}"
REGISTRY="${REGISTRY:-}"

echo -e "${BLUE}🏗️  Building COBOL-to-Kubernetes Demo${NC}"
echo "=================================="

# Function to print status
print_status() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Check prerequisites
check_prerequisites() {
    echo -e "${BLUE}🔍 Checking prerequisites...${NC}"
    
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed"
        exit 1
    fi
    print_status "Docker found"
    
    if ! command -v cobc &> /dev/null; then
        print_warning "GnuCOBOL not found locally (will use Docker build)"
    else
        print_status "GnuCOBOL found"
    fi
    
    if ! command -v node &> /dev/null; then
        print_warning "Node.js not found locally (will use Docker build)"
    else
        print_status "Node.js found"
    fi
}

# Build COBOL application locally (if possible)
build_cobol_local() {
    echo -e "${BLUE}🔨 Building COBOL application locally...${NC}"
    
    if command -v cobc &> /dev/null; then
        cd cobol
        make clean
        make
        
        # Test the build
        echo "Testing COBOL build..."
        ./interest-calc 1000 5.0 2 S > /dev/null
        print_status "COBOL application built and tested successfully"
        cd ..
    else
        print_warning "Skipping local COBOL build (GnuCOBOL not available)"
    fi
}

# Build Docker images
build_docker_images() {
    echo -e "${BLUE}🐳 Building Docker images...${NC}"
    
    # Build COBOL container
    echo "Building COBOL container..."
    docker build -t ${COBOL_IMAGE}:${VERSION} -f docker/Dockerfile .
    print_status "COBOL container built: ${COBOL_IMAGE}:${VERSION}"
    
    # Build API container (requires COBOL binary)
    echo "Building API container..."
    
    # First ensure we have the COBOL binary
    if [ ! -f "cobol/interest-calc" ]; then
        echo "Extracting COBOL binary from container..."
        docker run --rm -v $(pwd)/cobol:/output ${COBOL_IMAGE}:${VERSION} \
            sh -c "cp /usr/local/bin/interest-calc /output/"
        chmod +x cobol/interest-calc
    fi
    
    docker build -t ${API_IMAGE}:${VERSION} -f docker/Dockerfile.api .
    print_status "API container built: ${API_IMAGE}:${VERSION}"
}

# Test Docker images
test_docker_images() {
    echo -e "${BLUE}🧪 Testing Docker images...${NC}"
    
    # Test COBOL container
    echo "Testing COBOL container..."
    COBOL_OUTPUT=$(docker run --rm ${COBOL_IMAGE}:${VERSION} 2>&1)
    if echo "$COBOL_OUTPUT" | grep -q "CALCULATION COMPLETED SUCCESSFULLY"; then
        print_status "COBOL container test passed"
    else
        print_error "COBOL container test failed"
        echo "$COBOL_OUTPUT"
        exit 1
    fi
    
    # Test API container
    echo "Testing API container..."
    docker run --rm -d --name cobol-api-test -p 3001:3000 ${API_IMAGE}:${VERSION} > /dev/null
    sleep 5
    
    if curl -s http://localhost:3001/health | grep -q "healthy"; then
        print_status "API container test passed"
    else
        print_error "API container test failed"
        docker logs cobol-api-test
        docker stop cobol-api-test
        exit 1
    fi
    
    docker stop cobol-api-test > /dev/null
}

# Tag and push images (if registry specified)
push_images() {
    if [ -n "$REGISTRY" ]; then
        echo -e "${BLUE}📤 Pushing images to registry...${NC}"
        
        docker tag ${COBOL_IMAGE}:${VERSION} ${REGISTRY}/${COBOL_IMAGE}:${VERSION}
        docker tag ${API_IMAGE}:${VERSION} ${REGISTRY}/${API_IMAGE}:${VERSION}
        
        docker push ${REGISTRY}/${COBOL_IMAGE}:${VERSION}
        docker push ${REGISTRY}/${API_IMAGE}:${VERSION}
        
        print_status "Images pushed to ${REGISTRY}"
    else
        print_warning "No registry specified, skipping push"
    fi
}

# Generate build info
generate_build_info() {
    echo -e "${BLUE}📋 Generating build information...${NC}"
    
    cat > build-info.json << EOF
{
  "build_timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "version": "${VERSION}",
  "registry": "${REGISTRY}",
  "images": {
    "cobol": "${COBOL_IMAGE}:${VERSION}",
    "api": "${API_IMAGE}:${VERSION}"
  },
  "git_commit": "$(git rev-parse --short HEAD 2>/dev/null || echo 'unknown')",
  "git_branch": "$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo 'unknown')",
  "builder": "$(whoami)@$(hostname)",
  "docker_version": "$(docker --version)"
}
EOF
    
    print_status "Build info saved to build-info.json"
}

# Main execution
main() {
    echo "Starting build process..."
    echo "Version: ${VERSION}"
    echo "Registry: ${REGISTRY:-'(local only)'}"
    echo ""
    
    check_prerequisites
    build_cobol_local
    build_docker_images
    test_docker_images
    push_images
    generate_build_info
    
    echo ""
    echo -e "${GREEN}🎉 Build completed successfully!${NC}"
    echo ""
    echo "Built images:"
    echo "  - ${COBOL_IMAGE}:${VERSION}"
    echo "  - ${API_IMAGE}:${VERSION}"
    echo ""
    echo "Next steps:"
    echo "  1. Deploy to Kubernetes: ./scripts/deploy.sh"
    echo "  2. Run locally: ./scripts/run-local.sh"
    echo "  3. Run tests: ./scripts/test.sh"
}

# Handle script arguments
case "${1:-}" in
    --help|-h)
        echo "Usage: $0 [options]"
        echo ""
        echo "Environment variables:"
        echo "  VERSION    - Image version tag (default: latest)"
        echo "  REGISTRY   - Docker registry to push to (optional)"
        echo ""
        echo "Examples:"
        echo "  $0                                    # Build with default settings"
        echo "  VERSION=v1.0.0 $0                   # Build with specific version"
        echo "  REGISTRY=my-registry.com $0          # Build and push to registry"
        exit 0
        ;;
    *)
        main
        ;;
esac
