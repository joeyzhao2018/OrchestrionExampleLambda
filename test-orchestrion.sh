#!/bin/bash

# Test script to verify orchestrion instrumentation is working
set -e

echo "🔍 Testing Orchestrion instrumentation locally"
echo "=============================================="

cd lambda/hello-world-orchestrion

echo "📝 Running go mod tidy..."
go mod tidy

echo "🔧 Building with orchestrion..."
echo "Command: orchestrion go build -o test-bootstrap main.go"

# Build with orchestrion to see if it works
if orchestrion go build -o test-bootstrap main.go 2>&1; then
    echo "✅ Orchestrion build successful!"
    
    # Check if the binary was created
    if [ -f test-bootstrap ]; then
        echo "✅ Binary created: test-bootstrap"
        
        # Try to inspect the binary for our debug strings
        echo "🔍 Checking for instrumentation evidence..."
        if strings test-bootstrap | grep -q "DD-LAMBDA"; then
            echo "✅ Found DD-LAMBDA debug strings in binary"
        else
            echo "⚠️  No DD-LAMBDA debug strings found - instrumentation may not be working"
        fi
        
        # Clean up
        rm -f test-bootstrap
    else
        echo "❌ Binary was not created"
    fi
else
    echo "❌ Orchestrion build failed"
    exit 1
fi

echo ""
echo "🧪 Testing if orchestrion is detecting our integration..."
echo "Command: orchestrion -log-level=debug go build -o test-bootstrap main.go"

# Build with debug logging to see what orchestrion is doing
orchestrion -log-level=debug go build -o test-bootstrap main.go || echo "Build with debug logging failed"

# Clean up
rm -f test-bootstrap

echo ""
echo "✅ Test completed!"