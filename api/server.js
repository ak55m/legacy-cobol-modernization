const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const { spawn } = require('child_process');
const Joi = require('joi');
const swaggerUi = require('swagger-ui-express');
const YAML = require('yamljs');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(helmet());
app.use(cors());
app.use(morgan('combined'));
app.use(express.json());

// Load OpenAPI specification
const swaggerDocument = YAML.load(path.join(__dirname, 'swagger.yaml'));
app.use('/api-docs', swaggerUi.serve, swaggerUi.setup(swaggerDocument));

// Validation schema
const calculationSchema = Joi.object({
  principal: Joi.number().min(0.01).max(999999999.99).required()
    .description('Principal amount in dollars'),
  rate: Joi.number().min(0.01).max(100).required()
    .description('Annual interest rate as percentage'),
  years: Joi.number().integer().min(1).max(100).required()
    .description('Time period in years'),
  type: Joi.string().valid('simple', 'compound', 'S', 'C', 's', 'c').required()
    .description('Calculation type: simple or compound'),
  compoundFrequency: Joi.number().integer().min(1).max(365).default(1)
    .description('Compounding frequency per year (for compound interest)')
});

// Helper function to execute COBOL program
function executeCobolProgram(principal, rate, years, type, compoundFreq = 1) {
  return new Promise((resolve, reject) => {
    const cobolPath = '/usr/local/bin/interest-calc';
    const calcType = type.toUpperCase().charAt(0);
    
    const args = [
      principal.toString(),
      rate.toString(),
      years.toString(),
      calcType,
      compoundFreq.toString()
    ];

    console.log(`Executing COBOL program: ${cobolPath} ${args.join(' ')}`);
    
    const cobolProcess = spawn(cobolPath, args);
    let stdout = '';
    let stderr = '';

    cobolProcess.stdout.on('data', (data) => {
      stdout += data.toString();
    });

    cobolProcess.stderr.on('data', (data) => {
      stderr += data.toString();
    });

    cobolProcess.on('close', (code) => {
      if (code === 0) {
        // Parse JSON output from COBOL program
        try {
          const jsonStart = stdout.indexOf('{');
          if (jsonStart !== -1) {
            const jsonOutput = stdout.substring(jsonStart);
            const result = JSON.parse(jsonOutput);
            resolve({
              success: true,
              data: result,
              logs: stdout.substring(0, jsonStart).trim()
            });
          } else {
            reject(new Error('No JSON output found from COBOL program'));
          }
        } catch (parseError) {
          reject(new Error(`Failed to parse COBOL output: ${parseError.message}`));
        }
      } else {
        reject(new Error(`COBOL program exited with code ${code}: ${stderr}`));
      }
    });

    cobolProcess.on('error', (error) => {
      reject(new Error(`Failed to start COBOL program: ${error.message}`));
    });

    // Set timeout for long-running calculations
    setTimeout(() => {
      cobolProcess.kill();
      reject(new Error('COBOL program execution timeout'));
    }, 30000);
  });
}

// Health check endpoint
app.get('/health', (req, res) => {
  res.json({
    status: 'healthy',
    timestamp: new Date().toISOString(),
    service: 'COBOL Interest Calculator API',
    version: '1.0.0'
  });
});

// Main calculation endpoint
app.post('/calculate-interest', async (req, res) => {
  try {
    // Validate input
    const { error, value } = calculationSchema.validate(req.body);
    if (error) {
      return res.status(400).json({
        error: 'Validation failed',
        details: error.details.map(d => d.message)
      });
    }

    const { principal, rate, years, type, compoundFrequency } = value;

    // Execute COBOL program
    const result = await executeCobolProgram(
      principal, 
      rate, 
      years, 
      type, 
      compoundFrequency
    );

    // Return result with additional metadata
    res.json({
      success: true,
      timestamp: new Date().toISOString(),
      calculation: result.data,
      metadata: {
        service: 'Legacy COBOL Interest Calculator',
        execution_time_ms: Date.now() - req.startTime,
        cobol_logs: result.logs
      }
    });

  } catch (error) {
    console.error('Calculation error:', error);
    res.status(500).json({
      error: 'Calculation failed',
      message: error.message,
      timestamp: new Date().toISOString()
    });
  }
});

// Simple GET endpoint for quick testing
app.get('/calculate-interest', async (req, res) => {
  const { principal = 1000, rate = 5.0, years = 5, type = 'compound', freq = 12 } = req.query;
  
  try {
    const result = await executeCobolProgram(
      parseFloat(principal),
      parseFloat(rate),
      parseInt(years),
      type,
      parseInt(freq)
    );

    res.json({
      success: true,
      timestamp: new Date().toISOString(),
      calculation: result.data,
      note: 'Use POST method with JSON body for production usage'
    });
  } catch (error) {
    res.status(500).json({
      error: 'Calculation failed',
      message: error.message
    });
  }
});

// API information endpoint
app.get('/', (req, res) => {
  res.json({
    service: 'COBOL Interest Calculator API',
    version: '1.0.0',
    description: 'REST API wrapper for legacy COBOL interest calculation program',
    endpoints: {
      'GET /health': 'Health check',
      'POST /calculate-interest': 'Calculate interest (JSON body)',
      'GET /calculate-interest': 'Calculate interest (query parameters)',
      'GET /api-docs': 'API documentation (Swagger UI)'
    },
    example: {
      url: '/calculate-interest',
      method: 'POST',
      body: {
        principal: 1000,
        rate: 5.25,
        years: 3,
        type: 'compound',
        compoundFrequency: 12
      }
    }
  });
});

// Middleware to track request start time
app.use((req, res, next) => {
  req.startTime = Date.now();
  next();
});

// Error handling middleware
app.use((err, req, res, next) => {
  console.error('Unhandled error:', err);
  res.status(500).json({
    error: 'Internal server error',
    message: err.message,
    timestamp: new Date().toISOString()
  });
});

// 404 handler
app.use('*', (req, res) => {
  res.status(404).json({
    error: 'Endpoint not found',
    path: req.originalUrl,
    timestamp: new Date().toISOString()
  });
});

// Start server
app.listen(PORT, '0.0.0.0', () => {
  console.log(`🚀 COBOL Interest Calculator API running on port ${PORT}`);
  console.log(`📚 API Documentation: http://localhost:${PORT}/api-docs`);
  console.log(`🏥 Health Check: http://localhost:${PORT}/health`);
  console.log(`🧮 Quick Test: http://localhost:${PORT}/calculate-interest?principal=1000&rate=5&years=3&type=compound`);
});

module.exports = app;
