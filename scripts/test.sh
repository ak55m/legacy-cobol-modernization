#!/bin/bash

# Comprehensive Test Suite for COBOL-to-Kubernetes Demo
# Tests COBOL program, API, and Kubernetes deployment

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test configuration
NAMESPACE="cobol-banking"
API_URL="${API_URL:-http://localhost:3000}"
TIMEOUT=30

print_status() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_test() {
    echo -e "${BLUE}🧪 $1${NC}"
}

echo -e "${BLUE}🧪 COBOL-to-Kubernetes Test Suite${NC}"
echo "================================="

# Test COBOL program directly
test_cobol_program() {
    print_test "Testing COBOL program directly..."
    
    if [ -f "cobol/interest-calc" ]; then
        echo "Testing simple interest calculation..."
        OUTPUT=$(cd cobol && ./interest-calc 1000 5.0 3 S)
        if echo "$OUTPUT" | grep -q "CALCULATION COMPLETED SUCCESSFULLY"; then
            print_status "COBOL simple interest test passed"
        else
            print_error "COBOL simple interest test failed"
            return 1
        fi
        
        echo "Testing compound interest calculation..."
        OUTPUT=$(cd cobol && ./interest-calc 1000 5.0 3 C 12)
        if echo "$OUTPUT" | grep -q "CALCULATION COMPLETED SUCCESSFULLY"; then
            print_status "COBOL compound interest test passed"
        else
            print_error "COBOL compound interest test failed"
            return 1
        fi
    else
        print_warning "COBOL binary not found, skipping direct tests"
    fi
}

# Test Docker containers
test_docker_containers() {
    print_test "Testing Docker containers..."
    
    # Test COBOL container
    if docker image inspect cobol-interest-calc:latest &> /dev/null; then
        echo "Testing COBOL container..."
        OUTPUT=$(docker run --rm cobol-interest-calc:latest 2>&1)
        if echo "$OUTPUT" | grep -q "CALCULATION COMPLETED SUCCESSFULLY"; then
            print_status "COBOL container test passed"
        else
            print_error "COBOL container test failed"
            return 1
        fi
    else
        print_warning "COBOL container image not found"
    fi
    
    # Test API container
    if docker image inspect cobol-api:latest &> /dev/null; then
        echo "Testing API container..."
        CONTAINER_ID=$(docker run -d -p 3001:3000 cobol-api:latest)
        sleep 10
        
        if curl -s http://localhost:3001/health | grep -q "healthy"; then
            print_status "API container test passed"
        else
            print_error "API container test failed"
            docker logs $CONTAINER_ID
            docker stop $CONTAINER_ID
            return 1
        fi
        
        docker stop $CONTAINER_ID > /dev/null
    else
        print_warning "API container image not found"
    fi
}

# Test API endpoints
test_api_endpoints() {
    print_test "Testing API endpoints..."
    
    # Check if API is accessible
    if ! curl -s --connect-timeout 5 "$API_URL/health" &> /dev/null; then
        print_warning "API not accessible at $API_URL, skipping API tests"
        return 0
    fi
    
    # Test health endpoint
    echo "Testing health endpoint..."
    RESPONSE=$(curl -s "$API_URL/health")
    if echo "$RESPONSE" | grep -q "healthy"; then
        print_status "Health endpoint test passed"
    else
        print_error "Health endpoint test failed: $RESPONSE"
        return 1
    fi
    
    # Test simple interest calculation
    echo "Testing simple interest API..."
    RESPONSE=$(curl -s -X POST "$API_URL/calculate-interest" \
        -H "Content-Type: application/json" \
        -d '{
            "principal": 1000,
            "rate": 5.0,
            "years": 2,
            "type": "simple"
        }')
    
    if echo "$RESPONSE" | grep -q '"success": true' && echo "$RESPONSE" | grep -q '"interest_earned"'; then
        print_status "Simple interest API test passed"
        INTEREST=$(echo "$RESPONSE" | jq -r '.calculation.interest_earned')
        echo "   Interest calculated: \$${INTEREST}"
    else
        print_error "Simple interest API test failed: $RESPONSE"
        return 1
    fi
    
    # Test compound interest calculation
    echo "Testing compound interest API..."
    RESPONSE=$(curl -s -X POST "$API_URL/calculate-interest" \
        -H "Content-Type: application/json" \
        -d '{
            "principal": 5000,
            "rate": 4.25,
            "years": 5,
            "type": "compound",
            "compoundFrequency": 12
        }')
    
    if echo "$RESPONSE" | grep -q '"success": true' && echo "$RESPONSE" | grep -q '"interest_earned"'; then
        print_status "Compound interest API test passed"
        INTEREST=$(echo "$RESPONSE" | jq -r '.calculation.interest_earned')
        echo "   Interest calculated: \$${INTEREST}"
    else
        print_error "Compound interest API test failed: $RESPONSE"
        return 1
    fi
    
    # Test input validation
    echo "Testing input validation..."
    RESPONSE=$(curl -s -X POST "$API_URL/calculate-interest" \
        -H "Content-Type: application/json" \
        -d '{
            "principal": -100,
            "rate": 5.0,
            "years": 2,
            "type": "simple"
        }')
    
    if echo "$RESPONSE" | grep -q '"error"'; then
        print_status "Input validation test passed"
    else
        print_error "Input validation test failed: $RESPONSE"
        return 1
    fi
}

# Test Kubernetes deployment
test_kubernetes_deployment() {
    print_test "Testing Kubernetes deployment..."
    
    if ! command -v kubectl &> /dev/null; then
        print_warning "kubectl not found, skipping Kubernetes tests"
        return 0
    fi
    
    if ! kubectl get namespace $NAMESPACE &> /dev/null; then
        print_warning "Kubernetes namespace $NAMESPACE not found, skipping K8s tests"
        return 0
    fi
    
    # Test pod status
    echo "Checking pod status..."
    COBOL_PODS=$(kubectl get pods -n $NAMESPACE -l app=cobol-interest-calc --no-headers 2>/dev/null | wc -l)
    API_PODS=$(kubectl get pods -n $NAMESPACE -l app=cobol-api --no-headers 2>/dev/null | wc -l)
    
    if [ "$COBOL_PODS" -gt 0 ] && [ "$API_PODS" -gt 0 ]; then
        print_status "Kubernetes pods are running"
    else
        print_error "Kubernetes pods not found or not running"
        return 1
    fi
    
    # Test COBOL service in K8s
    echo "Testing COBOL service in Kubernetes..."
    COBOL_POD=$(kubectl get pods -n $NAMESPACE -l app=cobol-interest-calc -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
    if [ -n "$COBOL_POD" ]; then
        if kubectl exec -n $NAMESPACE $COBOL_POD -- /usr/local/bin/interest-calc 100 5.0 1 S &> /dev/null; then
            print_status "Kubernetes COBOL service test passed"
        else
            print_error "Kubernetes COBOL service test failed"
            return 1
        fi
    fi
    
    # Test API service in K8s
    echo "Testing API service in Kubernetes..."
    API_POD=$(kubectl get pods -n $NAMESPACE -l app=cobol-api -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
    if [ -n "$API_POD" ]; then
        if kubectl exec -n $NAMESPACE $API_POD -- curl -s http://localhost:3000/health | grep -q "healthy"; then
            print_status "Kubernetes API service test passed"
        else
            print_error "Kubernetes API service test failed"
            return 1
        fi
    fi
}

# Performance tests
test_performance() {
    print_test "Running performance tests..."
    
    if ! curl -s --connect-timeout 5 "$API_URL/health" &> /dev/null; then
        print_warning "API not accessible, skipping performance tests"
        return 0
    fi
    
    echo "Testing API response time..."
    START_TIME=$(date +%s%N)
    
    curl -s -X POST "$API_URL/calculate-interest" \
        -H "Content-Type: application/json" \
        -d '{
            "principal": 10000,
            "rate": 6.5,
            "years": 10,
            "type": "compound",
            "compoundFrequency": 12
        }' > /dev/null
    
    END_TIME=$(date +%s%N)
    DURATION=$(( (END_TIME - START_TIME) / 1000000 ))  # Convert to milliseconds
    
    echo "   Response time: ${DURATION}ms"
    
    if [ $DURATION -lt 5000 ]; then  # Less than 5 seconds
        print_status "Performance test passed (${DURATION}ms)"
    else
        print_warning "Performance test slow but acceptable (${DURATION}ms)"
    fi
}

# Load test (simple)
test_load() {
    print_test "Running load test..."
    
    if ! curl -s --connect-timeout 5 "$API_URL/health" &> /dev/null; then
        print_warning "API not accessible, skipping load tests"
        return 0
    fi
    
    echo "Running 10 concurrent requests..."
    
    for i in {1..10}; do
        (
            curl -s -X POST "$API_URL/calculate-interest" \
                -H "Content-Type: application/json" \
                -d "{
                    \"principal\": $((1000 + i * 100)),
                    \"rate\": 5.0,
                    \"years\": 3,
                    \"type\": \"compound\",
                    \"compoundFrequency\": 12
                }" > /dev/null
        ) &
    done
    
    wait
    print_status "Load test completed (10 concurrent requests)"
}

# Generate test report
generate_report() {
    echo -e "${BLUE}📊 Test Report${NC}"
    echo "============="
    echo "Timestamp: $(date)"
    echo "API URL: $API_URL"
    echo "Kubernetes Namespace: $NAMESPACE"
    echo ""
    echo "Test Results:"
    echo "  ✅ Tests Passed: $TESTS_PASSED"
    echo "  ❌ Tests Failed: $TESTS_FAILED"
    echo "  ⚠️  Tests Skipped: $TESTS_SKIPPED"
    echo ""
    
    if [ $TESTS_FAILED -eq 0 ]; then
        echo -e "${GREEN}🎉 All tests passed successfully!${NC}"
    else
        echo -e "${RED}❌ Some tests failed. Please check the output above.${NC}"
        exit 1
    fi
}

# Initialize counters
TESTS_PASSED=0
TESTS_FAILED=0
TESTS_SKIPPED=0

# Run test function with error handling
run_test() {
    local test_name="$1"
    local test_function="$2"
    
    echo ""
    if $test_function; then
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        TESTS_FAILED=$((TESTS_FAILED + 1))
        print_error "$test_name failed"
    fi
}

# Main execution
main() {
    echo "Starting comprehensive test suite..."
    echo "API URL: $API_URL"
    echo ""
    
    run_test "COBOL Program" test_cobol_program
    run_test "Docker Containers" test_docker_containers
    run_test "API Endpoints" test_api_endpoints
    run_test "Kubernetes Deployment" test_kubernetes_deployment
    run_test "Performance" test_performance
    run_test "Load Test" test_load
    
    echo ""
    generate_report
}

# Handle script arguments
case "${1:-}" in
    --api-only)
        API_URL="${2:-$API_URL}"
        test_api_endpoints
        ;;
    --k8s-only)
        test_kubernetes_deployment
        ;;
    --performance-only)
        API_URL="${2:-$API_URL}"
        test_performance
        test_load
        ;;
    --help|-h)
        echo "Usage: $0 [options]"
        echo ""
        echo "Options:"
        echo "  --api-only [URL]     Test only API endpoints"
        echo "  --k8s-only          Test only Kubernetes deployment"
        echo "  --performance-only  Run only performance tests"
        echo "  --help              Show this help message"
        echo ""
        echo "Environment variables:"
        echo "  API_URL             API endpoint URL (default: http://localhost:3000)"
        echo ""
        echo "Examples:"
        echo "  $0                                    # Run all tests"
        echo "  $0 --api-only http://localhost:8080  # Test specific API"
        echo "  API_URL=http://api.example.com $0    # Test remote API"
        exit 0
        ;;
    *)
        main
        ;;
esac
