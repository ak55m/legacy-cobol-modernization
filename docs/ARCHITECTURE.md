# Architecture Documentation

## Overview

This project demonstrates a **mainframe-to-cloud modernization strategy** using containerization and Kubernetes. Instead of rewriting legacy COBOL applications in modern languages, we containerize the existing COBOL programs and deploy them as microservices.

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                    Kubernetes Cluster                       │
├─────────────────────────────────────────────────────────────┤
│  ┌─────────────────┐    ┌─────────────────┐                │
│  │   Ingress       │    │  Load Balancer  │                │
│  │   Controller    │    │                 │                │
│  └─────────┬───────┘    └─────────┬───────┘                │
│            │                      │                        │
│  ┌─────────▼───────┐    ┌─────────▼───────┐                │
│  │   API Gateway   │    │   API Service   │                │
│  │   (Node.js)     │◄───┤   (3 replicas)  │                │
│  └─────────┬───────┘    └─────────┬───────┘                │
│            │                      │                        │
│            │              ┌───────▼───────┐                │
│            │              │  COBOL Service │                │
│            └─────────────►│  (2 replicas)  │                │
│                           └───────┬───────┘                │
│                                   │                        │
│                           ┌───────▼───────┐                │
│                           │ GnuCOBOL      │                │
│                           │ Runtime       │                │
│                           └───────────────┘                │
└─────────────────────────────────────────────────────────────┘
```

## Components

### 1. COBOL Interest Calculator (`INTCALC.CBL`)

**Purpose**: Core business logic for interest calculations
**Technology**: COBOL (GnuCOBOL compiler)
**Functionality**:
- Simple Interest: `I = P × R × T`
- Compound Interest: `A = P(1 + r/n)^(nt)`

**Key Features**:
- Traditional mainframe COBOL structure
- Linkage section for parameter passing
- Comprehensive error handling
- JSON output format for modern integration

### 2. C Wrapper (`wrapper.c`)

**Purpose**: Bridge between COBOL and modern systems
**Technology**: C language with libcob
**Functionality**:
- Command-line interface for COBOL program
- Parameter conversion and validation
- JSON output formatting
- Error handling and timeouts

### 3. REST API Service (`server.js`)

**Purpose**: Modern web interface for COBOL services
**Technology**: Node.js with Express
**Functionality**:
- RESTful API endpoints
- Input validation with Joi
- OpenAPI/Swagger documentation
- Health checks and monitoring
- CORS support

**Endpoints**:
- `GET /health` - Health check
- `POST /calculate-interest` - Interest calculation
- `GET /api-docs` - API documentation

### 4. Container Images

#### COBOL Container (`Dockerfile`)
- **Base**: Ubuntu 22.04
- **Runtime**: GnuCOBOL (libcob4)
- **Security**: Non-root user, read-only filesystem
- **Size**: ~100MB (optimized)

#### API Container (`Dockerfile.api`)
- **Base**: Node.js 18 slim
- **Runtime**: Node.js + GnuCOBOL
- **Security**: Non-root user, minimal privileges
- **Size**: ~200MB

### 5. Kubernetes Resources

#### Namespace (`namespace.yaml`)
- Isolated environment: `cobol-banking`
- Resource quotas and limits
- Network policies

#### Deployments
- **COBOL Service**: 2 replicas, resource limits
- **API Service**: 3 replicas, rolling updates
- Health checks and readiness probes

#### Services
- **ClusterIP**: Internal service discovery
- **LoadBalancer**: External access
- **NodePort**: Development access

#### Configuration
- **ConfigMaps**: Application settings
- **Secrets**: Sensitive data (demo values)

## Design Patterns

### 1. Lift and Shift Strategy

```
Legacy Mainframe → Containerized Service → Kubernetes Deployment
     COBOL      →    Docker Image    →    Cloud Native
```

**Benefits**:
- Preserve existing business logic
- Minimal code changes required
- Faster migration timeline
- Risk reduction

### 2. API Gateway Pattern

```
External Clients → API Gateway → COBOL Services
    (HTTP/JSON)  →   (Node.js)  →   (Native COBOL)
```

**Benefits**:
- Protocol translation (HTTP ↔ Native)
- Authentication and authorization
- Rate limiting and throttling
- Monitoring and logging

### 3. Microservices Architecture

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   Web UI    │    │   Mobile    │    │   Partner   │
│             │    │    App      │    │    API      │
└─────┬───────┘    └─────┬───────┘    └─────┬───────┘
      │                  │                  │
      └──────────────────┼──────────────────┘
                         │
              ┌──────────▼──────────┐
              │    API Gateway      │
              │    (Node.js)        │
              └──────────┬──────────┘
                         │
          ┌──────────────┼──────────────┐
          │              │              │
┌─────────▼───┐ ┌────────▼────┐ ┌───────▼────┐
│  Interest   │ │   Account   │ │  Reporting │
│  Service    │ │   Service   │ │   Service  │
│  (COBOL)    │ │  (COBOL)    │ │  (COBOL)   │
└─────────────┘ └─────────────┘ └────────────┘
```

## Scalability Considerations

### Horizontal Scaling
- **API Layer**: Stateless, can scale to N replicas
- **COBOL Layer**: CPU-bound calculations, scale based on load
- **Database**: External service (not included in demo)

### Resource Management
```yaml
resources:
  requests:
    memory: "64Mi"
    cpu: "50m"
  limits:
    memory: "128Mi"
    cpu: "100m"
```

### Auto-scaling (HPA)
```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: cobol-api-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: cobol-api
  minReplicas: 3
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
```

## Security Architecture

### Container Security
- **Non-root users**: All containers run as unprivileged users
- **Read-only filesystem**: Prevents runtime modifications
- **Minimal attack surface**: Only necessary packages installed
- **Security scanning**: Regular vulnerability assessments

### Network Security
- **Network policies**: Restrict inter-pod communication
- **TLS encryption**: HTTPS for external traffic
- **Service mesh**: Optional (Istio) for advanced security

### Secrets Management
- **Kubernetes Secrets**: Encrypted at rest
- **External secret stores**: HashiCorp Vault, AWS Secrets Manager
- **Rotation policies**: Regular credential updates

## Monitoring and Observability

### Metrics
- **Application metrics**: Response times, error rates
- **Infrastructure metrics**: CPU, memory, network
- **Business metrics**: Calculations per second, accuracy

### Logging
- **Structured logging**: JSON format for parsing
- **Centralized collection**: ELK stack or similar
- **Log levels**: DEBUG, INFO, WARN, ERROR

### Tracing
- **Distributed tracing**: Jaeger or Zipkin
- **Request correlation**: Track requests across services
- **Performance analysis**: Identify bottlenecks

## Deployment Strategies

### Blue-Green Deployment
```bash
# Deploy new version to "green" environment
kubectl apply -f k8s-green/

# Switch traffic from "blue" to "green"
kubectl patch service cobol-api-service -p '{"spec":{"selector":{"version":"green"}}}'

# Cleanup old "blue" environment
kubectl delete -f k8s-blue/
```

### Canary Deployment
```yaml
# Route 10% of traffic to new version
apiVersion: networking.istio.io/v1alpha3
kind: VirtualService
metadata:
  name: cobol-api-canary
spec:
  http:
  - match:
    - headers:
        canary:
          exact: "true"
    route:
    - destination:
        host: cobol-api-service
        subset: v2
  - route:
    - destination:
        host: cobol-api-service
        subset: v1
      weight: 90
    - destination:
        host: cobol-api-service
        subset: v2
      weight: 10
```

## Migration Roadmap

### Phase 1: Lift and Shift (Current)
- Containerize existing COBOL programs
- Deploy to Kubernetes
- Basic monitoring and logging

### Phase 2: Modernization
- Add caching layer (Redis)
- Implement circuit breakers
- Advanced monitoring (Prometheus/Grafana)

### Phase 3: Integration
- Connect to modern databases
- Implement event-driven architecture
- Add machine learning capabilities

### Phase 4: Optimization
- Performance tuning
- Cost optimization
- Advanced security features

## Cost Analysis

### Infrastructure Costs
- **Kubernetes cluster**: $200-500/month (3-node cluster)
- **Load balancer**: $20-50/month
- **Storage**: $10-30/month
- **Monitoring**: $50-100/month

### Operational Costs
- **Development time**: Reduced (no rewrite needed)
- **Testing effort**: Minimal (existing logic preserved)
- **Training**: Kubernetes skills for ops team
- **Maintenance**: Standard container maintenance

### Cost Savings
- **No application rewrite**: Save 6-12 months development
- **Preserved business logic**: Avoid regression risks
- **Cloud scalability**: Pay for what you use
- **Reduced licensing**: Open source stack
