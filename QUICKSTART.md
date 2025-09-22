# Quick Start Guide

Get the COBOL-to-Kubernetes demo running in 5 minutes!

## Prerequisites

- Docker Desktop
- kubectl (for Kubernetes deployment)
- curl (for testing)

## Option 1: Local Development (Fastest)

```bash
# 1. Build the application
./scripts/build.sh

# 2. Run locally with Docker Compose
./scripts/run-local.sh

# 3. Test the API
curl http://localhost:3000/health
curl 'http://localhost:3000/calculate-interest?principal=1000&rate=5&years=3&type=compound'
```

Access the API at: http://localhost:3000  
API Documentation: http://localhost:3000/api-docs

## Option 2: Kubernetes Deployment

```bash
# 1. Build the application
./scripts/build.sh

# 2. Deploy to Kubernetes
./scripts/deploy.sh

# 3. Port forward to access
kubectl port-forward -n cobol-banking service/cobol-api-internal 8080:3000

# 4. Test the deployment
curl http://localhost:8080/health
```

## Option 3: Direct COBOL Testing

```bash
# Build just the COBOL program
cd cobol
make

# Test directly
./interest-calc 1000 5.25 5 C 12
```

## API Examples

### Simple Interest
```bash
curl -X POST http://localhost:3000/calculate-interest \
  -H "Content-Type: application/json" \
  -d '{
    "principal": 1000,
    "rate": 5.0,
    "years": 3,
    "type": "simple"
  }'
```

### Compound Interest
```bash
curl -X POST http://localhost:3000/calculate-interest \
  -H "Content-Type: application/json" \
  -d '{
    "principal": 5000,
    "rate": 4.25,
    "years": 10,
    "type": "compound",
    "compoundFrequency": 12
  }'
```

## Cleanup

```bash
# Stop local services
./scripts/run-local.sh --stop

# Remove Kubernetes deployment
./scripts/deploy.sh --cleanup
```

## Next Steps

- Read [DEMO.md](docs/DEMO.md) for presentation guide
- See [ARCHITECTURE.md](docs/ARCHITECTURE.md) for technical details
- Run `./scripts/test.sh` for comprehensive testing

## Troubleshooting

**Build fails**: Ensure Docker is running  
**API not responding**: Wait 30 seconds after startup  
**Kubernetes issues**: Check cluster connection with `kubectl cluster-info`

Need help? Check the logs:
```bash
# Local
docker-compose logs cobol-api

# Kubernetes  
kubectl logs -n cobol-banking -l app=cobol-api
```
