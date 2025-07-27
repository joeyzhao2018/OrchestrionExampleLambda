#!/bin/bash

# Redeploy Lambda with enhanced debugging
set -e

echo "🔧 Redeploying Lambda with enhanced debugging..."
echo "================================================"

# Check for required environment variables
if [ -z "$DD_API_KEY" ]; then
    echo "⚠️  Warning: DD_API_KEY environment variable not set"
    echo "   Set it with: export DD_API_KEY=your_datadog_api_key"
    echo ""
fi

echo "🔄 Redeploying CDK stack with debugging enabled..."
npx cdk deploy HelloWorldLambdaStack --require-approval never

echo ""
echo "✅ Deployment complete!"
echo ""
echo "🔍 To test the Lambda function:"
echo "   1. Go to AWS Lambda console"
echo "   2. Find function: HelloWorldLambdaStack-HelloWorldFunction*"
echo "   3. Click 'Test' and create a test event"  
echo "   4. Check CloudWatch logs for debugging output:"
echo "      - Look for '[DD-LAMBDA]' messages"
echo "      - Verify orchestrion instrumentation is active"
echo "      - Check environment variables are set correctly"
echo ""
echo "🏷️  Expected debug output:"
echo "   [DD-LAMBDA] Orchestrion instrumentation: lambda.Start() called"
echo "   [DD-LAMBDA] Initializing Datadog tracer for Lambda..."
echo "   [DD-LAMBDA] Environment variables: ..."
echo "   [DD-LAMBDA] Starting span: aws.lambda.invoke for service: lambda-orchestrion"
echo ""
echo "📊 If traces don't appear in Datadog APM, check:"
echo "   - DD_API_KEY is correct"  
echo "   - Lambda has internet access"
echo "   - Datadog extension is working"