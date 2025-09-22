# Multi-stage build for COBOL application
FROM ubuntu:22.04 AS builder

# Install GnuCOBOL and build dependencies
RUN apt-get update && apt-get install -y \
    gnucobol \
    libcob4-dev \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /app

# Copy COBOL source code
COPY cobol/ ./cobol/

# Build the COBOL application
WORKDIR /app/cobol
RUN make clean && make

# Test the build
RUN ./interest-calc 1000 5.0 2 S

# Runtime stage - smaller image
FROM ubuntu:22.04

# Install only runtime dependencies
RUN apt-get update && apt-get install -y \
    libcob4 \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user for security
RUN useradd -r -s /bin/false cobolapp

# Copy built application from builder stage
COPY --from=builder /app/cobol/interest-calc /usr/local/bin/interest-calc

# Make it executable
RUN chmod +x /usr/local/bin/interest-calc

# Switch to non-root user
USER cobolapp

# Set working directory
WORKDIR /app

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
  CMD /usr/local/bin/interest-calc 100 5.0 1 S > /dev/null || exit 1

# Default command - run with demo values
CMD ["/usr/local/bin/interest-calc", "1000", "5.25", "5", "C", "12"]
