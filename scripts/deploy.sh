#!/bin/bash

# COBOL-to-Kubernetes Deployment Script
# Deploys the COBOL application to Kubernetes

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="cobol-banking"
KUBECTL_TIMEOUT="300s"
VERSION="${VERSION:-latest}"

echo -e "${BLUE}🚀 Deploying COBOL-to-Kubernetes Demo${NC}"
echo "====================================="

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
    
    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl is not installed"
        exit 1
    fi
    print_status "kubectl found"
    
    # Check if kubectl can connect to cluster
    if ! kubectl cluster-info &> /dev/null; then
        print_error "Cannot connect to Kubernetes cluster"
        exit 1
    fi
    print_status "Kubernetes cluster accessible"
    
    # Check if images exist
    if ! docker image inspect cobol-interest-calc:${VERSION} &> /dev/null; then
        print_error "COBOL image not found. Run ./scripts/build.sh first"
        exit 1
    fi
    
    if ! docker image inspect cobol-api:${VERSION} &> /dev/null; then
        print_error "API image not found. Run ./scripts/build.sh first"
        exit 1
    fi
    print_status "Docker images found"
}

# Create namespace
create_namespace() {
    echo -e "${BLUE}📁 Creating namespace...${NC}"
    
    if kubectl get namespace ${NAMESPACE} &> /dev/null; then
        print_warning "Namespace ${NAMESPACE} already exists"
    else
        kubectl apply -f k8s/namespace.yaml
        print_status "Namespace ${NAMESPACE} created"
    fi
}

# Deploy configuration
deploy_config() {
    echo -e "${BLUE}⚙️  Deploying configuration...${NC}"
    
    kubectl apply -f k8s/configmap.yaml
    print_status "ConfigMap and Secrets deployed"
}

# Deploy COBOL service
deploy_cobol_service() {
    echo -e "${BLUE}🔧 Deploying COBOL service...${NC}"
    
    kubectl apply -f k8s/cobol-deployment.yaml
    kubectl apply -f k8s/services.yaml
    
    # Wait for deployment to be ready
    echo "Waiting for COBOL deployment to be ready..."
    kubectl wait --for=condition=available --timeout=${KUBECTL_TIMEOUT} \
        deployment/cobol-interest-calc -n ${NAMESPACE}
    
    print_status "COBOL service deployed and ready"
}

# Deploy API service
deploy_api_service() {
    echo -e "${BLUE}🌐 Deploying API service...${NC}"
    
    kubectl apply -f k8s/api-deployment.yaml
    
    # Wait for deployment to be ready
    echo "Waiting for API deployment to be ready..."
    kubectl wait --for=condition=available --timeout=${KUBECTL_TIMEOUT} \
        deployment/cobol-api -n ${NAMESPACE}
    
    print_status "API service deployed and ready"
}

# Deploy ingress
deploy_ingress() {
    echo -e "${BLUE}🌍 Deploying ingress...${NC}"
    
    # Check if ingress controller exists
    if kubectl get ingressclass nginx &> /dev/null; then
        kubectl apply -f k8s/ingress.yaml
        print_status "Ingress deployed"
    else
        print_warning "NGINX ingress controller not found, skipping ingress deployment"
        print_warning "You can access the service via NodePort or LoadBalancer"
    fi
}

# Verify deployment
verify_deployment() {
    echo -e "${BLUE}🔍 Verifying deployment...${NC}"
    
    # Check pod status
    echo "Checking pod status..."
    kubectl get pods -n ${NAMESPACE} -l app=cobol-interest-calc
    kubectl get pods -n ${NAMESPACE} -l app=cobol-api
    
    # Check service status
    echo "Checking service status..."
    kubectl get services -n ${NAMESPACE}
    
    # Test COBOL service health
    echo "Testing COBOL service..."
    COBOL_POD=$(kubectl get pods -n ${NAMESPACE} -l app=cobol-interest-calc -o jsonpath='{.items[0].metadata.name}')
    if kubectl exec -n ${NAMESPACE} ${COBOL_POD} -- /usr/local/bin/interest-calc 100 5.0 1 S &> /dev/null; then
        print_status "COBOL service health check passed"
    else
        print_error "COBOL service health check failed"
    fi
    
    # Test API service health
    echo "Testing API service..."
    API_POD=$(kubectl get pods -n ${NAMESPACE} -l app=cobol-api -o jsonpath='{.items[0].metadata.name}')
    if kubectl exec -n ${NAMESPACE} ${API_POD} -- curl -s http://localhost:3000/health | grep -q "healthy"; then
        print_status "API service health check passed"
    else
        print_error "API service health check failed"
    fi
}

# Get access information
get_access_info() {
    echo -e "${BLUE}🔗 Getting access information...${NC}"
    
    # Get LoadBalancer external IP (if available)
    EXTERNAL_IP=$(kubectl get service cobol-api-service -n ${NAMESPACE} -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")
    
    if [ -n "$EXTERNAL_IP" ]; then
        echo "🌐 External Access:"
        echo "   API URL: http://${EXTERNAL_IP}"
        echo "   Health Check: http://${EXTERNAL_IP}/health"
        echo "   API Docs: http://${EXTERNAL_IP}/api-docs"
    else
        # Get NodePort info
        NODE_PORT=$(kubectl get service cobol-api-service -n ${NAMESPACE} -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null || echo "")
        if [ -n "$NODE_PORT" ]; then
            NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="ExternalIP")].address}' 2>/dev/null || echo "localhost")
            echo "🌐 NodePort Access:"
            echo "   API URL: http://${NODE_IP}:${NODE_PORT}"
            echo "   Health Check: http://${NODE_IP}:${NODE_PORT}/health"
        fi
    fi
    
    echo ""
    echo "🔧 Port Forward (for local testing):"
    echo "   kubectl port-forward -n ${NAMESPACE} service/cobol-api-internal 8080:3000"
    echo "   Then access: http://localhost:8080"
    
    echo ""
    echo "📊 Monitoring Commands:"
    echo "   kubectl logs -n ${NAMESPACE} -l app=cobol-api -f"
    echo "   kubectl logs -n ${NAMESPACE} -l app=cobol-interest-calc -f"
    echo "   kubectl get pods -n ${NAMESPACE} -w"
}

# Cleanup function
cleanup() {
    if [ "${1:-}" == "--cleanup" ]; then
        echo -e "${BLUE}🧹 Cleaning up deployment...${NC}"
        kubectl delete namespace ${NAMESPACE} --ignore-not-found=true
        print_status "Deployment cleaned up"
        exit 0
    fi
}

# Main execution
main() {
    echo "Starting deployment process..."
    echo "Namespace: ${NAMESPACE}"
    echo "Version: ${VERSION}"
    echo ""
    
    check_prerequisites
    create_namespace
    deploy_config
    deploy_cobol_service
    deploy_api_service
    deploy_ingress
    verify_deployment
    get_access_info
    
    echo ""
    echo -e "${GREEN}🎉 Deployment completed successfully!${NC}"
    echo ""
    echo "Quick test:"
    echo "  kubectl port-forward -n ${NAMESPACE} service/cobol-api-internal 8080:3000"
    echo "  curl http://localhost:8080/health"
}

# Handle script arguments
case "${1:-}" in
    --cleanup)
        cleanup --cleanup
        ;;
    --help|-h)
        echo "Usage: $0 [options]"
        echo ""
        echo "Options:"
        echo "  --cleanup    Remove the entire deployment"
        echo "  --help       Show this help message"
        echo ""
        echo "Environment variables:"
        echo "  VERSION      Image version to deploy (default: latest)"
        echo ""
        echo "Examples:"
        echo "  $0                     # Deploy with default settings"
        echo "  VERSION=v1.0.0 $0     # Deploy specific version"
        echo "  $0 --cleanup          # Remove deployment"
        exit 0
        ;;
    *)
        main
        ;;
esac
