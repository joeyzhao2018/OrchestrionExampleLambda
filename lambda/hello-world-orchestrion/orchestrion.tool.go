//go:build tools

package tools

import (
	_ "github.com/DataDog/orchestrion"
	_ "github.com/DataDog/dd-trace-go/contrib/aws/aws-lambda-go/v2" // integration
)