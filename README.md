# COBOL-to-Kubernetes: Mainframe Modernization Demo

This project demonstrates how legacy COBOL applications can be containerized and deployed to Kubernetes, enabling mainframe-to-cloud migration without complete application rewrites.

## Use Case: Banking Interest Calculator

A traditional bank has a critical COBOL program that calculates interest on customer accounts. Instead of rewriting this battle-tested logic in Java or Python, we containerize the existing COBOL program and deploy it as a microservice in a cloud-native environment.

## Architecture

```
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐
│   REST API      │    │   COBOL Service  │    │   Kubernetes    │
│   (Node.js)     │───▶│   (GnuCOBOL)     │───▶│   Cluster       │
│                 │    │                  │    │                 │
└─────────────────┘    └──────────────────┘    └─────────────────┘
```

## Project Structure

- `cobol/` - COBOL source code and programs
- `api/` - REST API wrapper (Node.js/Express)
- `docker/` - Dockerfiles and container configurations
- `k8s/` - Kubernetes deployment manifests
- `scripts/` - Build and deployment scripts
- `docs/` - Additional documentation

## Quick Start

1. Build the COBOL container: `./scripts/build.sh`
2. Deploy to Kubernetes: `kubectl apply -f k8s/`
3. Test the API: `curl http://localhost:8080/calculate-interest`

## Benefits Demonstrated

- **Preserve Investment**: Keep existing, tested COBOL logic
- **Cloud Native**: Deploy alongside modern microservices
- **Scalable**: Kubernetes handles scaling and availability
- **Maintainable**: Clear separation of concerns with API wrapper
