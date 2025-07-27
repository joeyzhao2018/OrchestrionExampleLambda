import * as cdk from 'aws-cdk-lib';
import * as lambda from "aws-cdk-lib/aws-lambda";
import * as apigateway from "aws-cdk-lib/aws-apigateway";
import { Construct } from "constructs";
import { DockerImage } from "aws-cdk-lib";
export class HelloWorldLambdaStack extends cdk.Stack {
  constructor(scope: Construct, id: string, props?: cdk.StackProps) {
    super(scope, id, props);

    // Create the Go Lambda function
    const helloWorldFunction = new lambda.Function(this, "HelloWorldFunction", {
      runtime: lambda.Runtime.PROVIDED_AL2023,
      handler: "bootstrap",
      code: lambda.Code.fromAsset("../", {
        bundling: {
          image: DockerImage.fromRegistry("golang:1.23"),
          command: [
            "bash",
            "-c",
            `cp -r /asset-input/dd-trace-go /tmp/dd-trace-go && cd /asset-input/hello-world-lambda/lambda/hello-world-orchestrion && GOCACHE=/tmp go mod tidy && go install github.com/DataDog/orchestrion@latest && GOCACHE=/tmp GOARCH=amd64 GOOS=linux orchestrion go build -tags lambda.norpc -o /asset-output/bootstrap main.go`,
          ],
          user: "root",
        },
      }),
      timeout: cdk.Duration.seconds(30),
      memorySize: 128,
      environment: {
        DD_API_KEY: process.env.DD_API_KEY || "your_datadog_api_key_here",
        DD_SERVICE: "lambda-orchestrion",
        DD_SITE: "datadoghq.com",
        DD_TRACE_ENABLED: "true",
        DD_TRACE_MANAGED_SERVICES: "true",
        DD_COLD_START_TRACING: "false",
        DD_ENV: "joey",
      },
    });

    // // Create API Gateway
    // const api = new apigateway.RestApi(this, "HelloWorldApi", {
    //   restApiName: "Hello World Service",
    //   description: "This service serves a simple hello world message.",
    // });

    // // Create Lambda integration
    // const helloWorldIntegration = new apigateway.LambdaIntegration(
    //   helloWorldFunction
    // );

    // // Add method to API Gateway
    // api.root.addMethod("GET", helloWorldIntegration);

    // // Output the API Gateway URL
    // new cdk.CfnOutput(this, "ApiUrl", {
    //   value: api.url,
    //   description: "URL of the API Gateway",
    // });
  }
}

// App
const app = new cdk.App();
new HelloWorldLambdaStack(app, "HelloWorldLambdaStack", {
  env: {
    account: process.env.CDK_DEFAULT_ACCOUNT,
    region: process.env.CDK_DEFAULT_REGION,
  },
});
