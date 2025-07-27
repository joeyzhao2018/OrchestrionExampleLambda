#!/bin/bash

# Deploy script for Orchestrion-instrumented Lambda
# This script demonstrates the deployment process for the automatic instrumentation version

set -e

echo "🚀 Deploying AWS Lambda with Orchestrion Auto-Instrumentation"
echo "============================================================"

# Check for required environment variables
if [ -z "$DD_API_KEY" ]; then
    echo "⚠️  Warning: DD_API_KEY environment variable not set"
    echo "   Set it with: export DD_API_KEY=your_datadog_api_key"
fi

# Navigate to project directory
cd "$(dirname "$0")"

echo "📝 Building and deploying with CDK..."
echo "   Using hello-world-orchestrion Lambda function"
echo "   Build command: orchestrion go build (automatic instrumentation)"

# Deploy using CDK
npx cdk deploy HelloWorldLambdaStack --require-approval never

echo ""
echo "✅ Deployment complete!"
echo ""
echo "🔍 Key differences from manual instrumentation:"
echo "   ✓ No code changes required in main.go"
echo "   ✓ lambda.Start() automatically becomes lambdatrace.Start()"  
echo "   ✓ Orchestrion handles all tracing setup at compile time"
echo "   ✓ Zero runtime instrumentation overhead"
echo ""
echo "📊 Check Datadog APM for traces from service: lambda-orchestrion"
echo "🏷️  Environment: joey"

# Optional: Display the function ARN
echo ""
echo "🔗 Lambda Function Details:"
aws lambda get-function --function-name HelloWorldLambdaStack-HelloWorldFunction* --query 'Configuration.[FunctionName,FunctionArn]' --output table 2>/dev/null || echo "   (Run 'aws configure' to see function details)"