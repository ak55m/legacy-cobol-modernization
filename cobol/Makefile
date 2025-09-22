# Makefile for COBOL Interest Calculator
# Uses GnuCOBOL (OpenCOBOL) compiler

CC = gcc
COBC = cobc
CFLAGS = -Wall -O2
COBFLAGS = -x -std=cobol2014

# Target executable
TARGET = interest-calc
COBOL_OBJ = INTCALC.o
C_WRAPPER = wrapper.c

# Default target
all: $(TARGET)

# Compile COBOL program to object file
$(COBOL_OBJ): INTCALC.CBL
	$(COBC) $(COBFLAGS) -c INTCALC.CBL

# Compile C wrapper and link with COBOL object
$(TARGET): $(COBOL_OBJ) $(C_WRAPPER)
	$(COBC) $(COBFLAGS) -o $(TARGET) $(C_WRAPPER) $(COBOL_OBJ)

# Test the program
test: $(TARGET)
	@echo "Testing Simple Interest Calculation:"
	./$(TARGET) 1000 5.5 3 S
	@echo ""
	@echo "Testing Compound Interest Calculation:"
	./$(TARGET) 1000 5.5 3 C 12

# Clean build artifacts
clean:
	rm -f $(TARGET) $(COBOL_OBJ) *.i *.c.h *.c.l.h

# Install dependencies (Ubuntu/Debian)
install-deps:
	sudo apt-get update
	sudo apt-get install -y gnucobol libcob4-dev build-essential

# Install dependencies (RHEL/CentOS)
install-deps-rhel:
	sudo yum install -y gnucobol gnucobol-devel gcc make

# Docker build helper
docker-build:
	docker build -t cobol-interest-calc -f ../docker/Dockerfile ..

.PHONY: all test clean install-deps install-deps-rhel docker-build
