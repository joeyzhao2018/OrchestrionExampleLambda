# AWS Lambda Go Orchestrion Migration Guide

This guide demonstrates migrating from manual Datadog Lambda instrumentation to automatic Orchestrion-based instrumentation.

## Project Structure

```
hello-world-lambda/
├── lambda/
│   ├── hello-world/                    # Original Lambda (no instrumentation)
│   ├── hello-world-manual/             # Manual Datadog instrumentation
│   └── hello-world-orchestrion/        # Automatic Orchestrion instrumentation
└── lib/
    └── hello-world-lambda-stack.ts     # CDK deployment configuration
```

## Migration Comparison

### 1. Original Lambda (No Instrumentation)

**File:** `lambda/hello-world/main.go`
```go
import "github.com/aws/aws-lambda-go/lambda"

func main() {
    lambda.Start(handler)  // No tracing
}
```

**Build Command:**
```bash
GOOS=linux GOARCH=amd64 go build -tags lambda.norpc -o bootstrap main.go
```

### 2. Manual Datadog Instrumentation

**File:** `lambda/hello-world-manual/main.go`
```go
import (
    "github.com/aws/aws-lambda-go/lambda"
    lambdatrace "github.com/DataDog/dd-trace-go/contrib/aws/aws-lambda-go/v2"
    "github.com/DataDog/dd-trace-go/v2/ddtrace/tracer"
)

func main() {
    tracer.Start()                                        // Manual tracer setup
    defer tracer.Stop()                                   // Manual cleanup
    lambdatrace.Start(handler, lambdatrace.WithServiceName("hello-world-manual"))  // Manual wrapping
}
```

**Build Command:**
```bash
GOOS=linux GOARCH=amd64 go build -tags lambda.norpc -o bootstrap main.go
```

**Required Changes:**
- ✅ Import tracing libraries
- ✅ Initialize tracer
- ✅ Wrap handler explicitly
- ✅ Manage tracer lifecycle

### 3. Orchestrion Auto-Instrumentation

**File:** `lambda/hello-world-orchestrion/main.go`
```go
import "github.com/aws/aws-lambda-go/lambda"

func main() {
    lambda.Start(handler)  // Automatically instrumented by orchestrion!
}
```

**File:** `lambda/hello-world-orchestrion/orchestrion.tool.go`
```go
//go:build tools

package tools

import (
    _ "github.com/DataDog/orchestrion"
    _ "github.com/DataDog/dd-trace-go/contrib/aws/aws-lambda-go/v2" // integration
)
```

**Build Command:**
```bash
go install github.com/DataDog/orchestrion@latest
GOOS=linux GOARCH=amd64 orchestrion go build -tags lambda.norpc -o bootstrap main.go
```

**Required Changes:**
- ✅ Add `orchestrion.tool.go` file
- ✅ Update build command to use `orchestrion go build`
- ❌ No code changes needed!

## CDK Build Configuration

### Original Build Configuration

```typescript
code: lambda.Code.fromAsset("../", {
  bundling: {
    image: DockerImage.fromRegistry("golang:1.23"),
    command: [
      "bash", "-c",
      `cd /asset-input/hello-world-lambda/lambda/hello-world && 
       GOOS=linux GOARCH=amd64 go build -tags lambda.norpc -o /asset-output/bootstrap main.go`
    ],
  },
}),
```

### Orchestrion Build Configuration

```typescript
code: lambda.Code.fromAsset("../", {
  bundling: {
    image: DockerImage.fromRegistry("golang:1.23"),
    command: [
      "bash", "-c",
      `cp -r /asset-input/dd-trace-go /tmp/dd-trace-go && 
       cd /asset-input/hello-world-lambda/lambda/hello-world-orchestrion && 
       GOCACHE=/tmp go mod tidy && 
       go install github.com/DataDog/orchestrion@latest && 
       GOCACHE=/tmp GOARCH=amd64 GOOS=linux orchestrion go build -tags lambda.norpc -o /asset-output/bootstrap main.go`
    ],
  },
}),
```

**Key Changes:**
1. **Copy dd-trace-go**: `cp -r /asset-input/dd-trace-go /tmp/dd-trace-go` - Makes local dd-trace-go available
2. **Install Orchestrion**: `go install github.com/DataDog/orchestrion@latest` - Installs orchestrion tool
3. **Use Orchestrion Build**: `orchestrion go build` instead of `go build` - Enables automatic instrumentation

## Build Process Comparison

### Manual Instrumentation Build Process

```mermaid
graph LR
    A[Source Code] --> B[Go Compiler]
    B --> C[Binary with Manual Tracing]
    C --> D[Lambda Package]
```

1. Developer manually adds tracing code
2. Standard Go compilation
3. Runtime wrapper intercepts Lambda calls

### Orchestrion Build Process

```mermaid
graph LR
    A[Source Code] --> B[Orchestrion AST Analysis]
    B --> C[Code Generation/Injection]
    C --> D[Go Compiler]
    D --> E[Binary with Auto Tracing] 
    E --> F[Lambda Package]
```

1. Orchestrion analyzes source code AST
2. Automatically injects tracing instrumentation
3. Standard Go compilation of instrumented code
4. No runtime overhead for instrumentation setup

## Environment Variables

Both approaches use the same Datadog environment variables:

```typescript
environment: {
  DD_API_KEY: process.env.DD_API_KEY || "your_datadog_api_key_here",
  DD_SERVICE: "lambda-orchestrion",
  DD_SITE: "datadoghq.com",
  DD_TRACE_ENABLED: "true",
  DD_TRACE_MANAGED_SERVICES: "true",
  DD_COLD_START_TRACING: "false",
  DD_ENV: "joey",
},
```

## Benefits of Orchestrion Approach

### Code Simplicity
- **Manual**: Requires imports, wrapper calls, tracer lifecycle management
- **Orchestrion**: Zero code changes, automatic instrumentation

### Consistency
- **Manual**: Easy to forget instrumentation in some functions
- **Orchestrion**: Guarantees all Lambda entry points are instrumented

### Maintenance
- **Manual**: Must update instrumentation when Lambda patterns change
- **Orchestrion**: Instrumentation automatically follows code structure

### Performance
- **Manual**: Runtime wrapper overhead on every invocation
- **Orchestrion**: Compile-time instrumentation, zero runtime setup overhead

### Migration Path
- **Manual**: Requires code changes across entire codebase
- **Orchestrion**: Can be adopted incrementally, function by function

## Orchestrion Configuration Details

The orchestrion integration is defined in `dd-trace-go/contrib/aws/aws-lambda-go/orchestrion.yml`:

```yaml
aspects:
  - id: lambda.Start
    join-point:
      function-call: github.com/aws/aws-lambda-go/lambda.Start
    advice:
      - wrap-expression:
          imports:
            lambdatrace: github.com/DataDog/dd-trace-go/contrib/aws/aws-lambda-go/v2
          template: |-
            lambdatrace.Start({{ index .AST.Args 0 }})
```

This configuration tells Orchestrion:
1. **Intercept** all calls to `lambda.Start()`
2. **Replace** them with calls to `lambdatrace.Start()`
3. **Import** the necessary tracing libraries automatically

## Deployment Instructions

### Deploy Original Lambda
```bash
cd hello-world-lambda
npm run cdk deploy -- --parameters functionPath=lambda/hello-world
```

### Deploy Manual Instrumentation
```bash
cd hello-world-lambda  
npm run cdk deploy -- --parameters functionPath=lambda/hello-world-manual
```

### Deploy Orchestrion Version
```bash
cd hello-world-lambda
npm run cdk deploy  # Uses hello-world-orchestrion by default
```

## Testing

All three versions should produce the same functionality:
- API Gateway integration works identically
- Response format is the same
- Only the instrumentation method differs

The Orchestrion version will automatically send traces to Datadog without any code changes, providing the same observability as the manual version but with zero maintenance overhead.

## Migration Checklist

When migrating from manual to Orchestrion instrumentation:

- [ ] Create `orchestrion.tool.go` file
- [ ] Update `go.mod` to include orchestrion dependency
- [ ] Remove manual tracing imports from `main.go`
- [ ] Remove manual `tracer.Start()` and wrapper calls
- [ ] Update build command to use `orchestrion go build`
- [ ] Test that tracing still works in deployed environment
- [ ] Verify same trace data appears in Datadog APM

The result: Same tracing functionality with significantly less code and maintenance overhead!