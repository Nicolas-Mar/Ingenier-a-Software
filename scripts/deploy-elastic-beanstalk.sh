#!/bin/bash

# Elastic Beanstalk Deployment Script for Inventory Management PWA
# This script automates the deployment of the application to AWS Elastic Beanstalk

set -e  # Exit on any error

# Configuration
APPLICATION_NAME="inventory-pwa"
ENVIRONMENT_NAME="inventory-production"
REGION="us-east-1"
PLATFORM_VERSION="Node.js 18"
INSTANCE_TYPE="t3.micro"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}🚀 Starting Elastic Beanstalk Deployment for Inventory Management PWA${NC}"

# Check if EB CLI is installed
if ! command -v eb &> /dev/null; then
    echo -e "${RED}❌ EB CLI is not installed. Please install it first:${NC}"
    echo "  pip install awsebcli"
    echo "  or: pip3 install awsebcli"
    exit 1
fi

# Check if AWS CLI is configured
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}❌ AWS credentials not configured. Please run 'aws configure' first.${NC}"
    exit 1
fi

echo -e "${YELLOW}📋 Configuration:${NC}"
echo "  Application: $APPLICATION_NAME"
echo "  Environment: $ENVIRONMENT_NAME"
echo "  Region: $REGION"
echo "  Platform: $PLATFORM_VERSION"
echo "  Instance Type: $INSTANCE_TYPE"
echo ""

# Check if we're in the right directory
if [ ! -f "package.json" ] || [ ! -f "server.js" ]; then
    echo -e "${RED}❌ Please run this script from the project root directory.${NC}"
    exit 1
fi

# Check if .ebextensions directory exists
if [ ! -d ".ebextensions" ]; then
    echo -e "${RED}❌ .ebextensions directory not found. Please ensure all configuration files are in place.${NC}"
    exit 1
fi

# Initialize EB application if not already done
if [ ! -f ".elasticbeanstalk/config.yml" ]; then
    echo -e "${YELLOW}🔧 Initializing Elastic Beanstalk application...${NC}"
    eb init $APPLICATION_NAME --region $REGION --platform "$PLATFORM_VERSION"
else
    echo -e "${GREEN}✅ Elastic Beanstalk already initialized${NC}"
fi

# Check if environment exists
echo -e "${YELLOW}🔍 Checking if environment exists...${NC}"
if eb list | grep -q $ENVIRONMENT_NAME; then
    echo -e "${GREEN}✅ Environment $ENVIRONMENT_NAME exists${NC}"
    echo -e "${YELLOW}🔄 Deploying to existing environment...${NC}"
    eb deploy $ENVIRONMENT_NAME --timeout 20
else
    echo -e "${YELLOW}🆕 Creating new environment...${NC}"
    eb create $ENVIRONMENT_NAME \
        --instance-type $INSTANCE_TYPE \
        --platform "$PLATFORM_VERSION" \
        --region $REGION \
        --timeout 20 \
        --single-instance
fi

# Set environment variables
echo -e "${YELLOW}⚙️ Setting environment variables...${NC}"
eb setenv \
    NODE_ENV=production \
    PORT=80 \
    DB_HOST=localhost \
    DB_PORT=5432 \
    DB_NAME=inventory_db \
    DB_USER=inventory_user \
    DB_PASSWORD=secure_password_123 \
    AWS_REGION=$REGION

# Get environment URL
echo -e "${YELLOW}🔍 Getting environment URL...${NC}"
ENVIRONMENT_URL=$(eb status | grep "CNAME" | awk '{print $2}')

if [ -z "$ENVIRONMENT_URL" ]; then
    echo -e "${RED}❌ Could not get environment URL${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Deployment completed!${NC}"
echo ""
echo -e "${GREEN}🎉 Deployment Summary:${NC}"
echo "  Application: $APPLICATION_NAME"
echo "  Environment: $ENVIRONMENT_NAME"
echo "  URL: http://$ENVIRONMENT_URL"
echo ""
echo -e "${YELLOW}📋 Useful commands:${NC}"
echo "  View logs: eb logs"
echo "  SSH to instance: eb ssh"
echo "  Open application: eb open"
echo "  Check status: eb status"
echo "  Terminate environment: eb terminate $ENVIRONMENT_NAME"
echo ""

# Test the application
echo -e "${YELLOW}🔍 Testing application...${NC}"
echo -e "${YELLOW}⏳ Waiting for application to start (this may take 2-3 minutes)...${NC}"
sleep 60  # Wait for deployment to complete

echo -e "${YELLOW}🔍 Testing health endpoint...${NC}"
if curl -f http://$ENVIRONMENT_URL/health &> /dev/null; then
    echo -e "${GREEN}✅ Application is running successfully!${NC}"
    echo -e "${GREEN}🌐 Access your application at: http://$ENVIRONMENT_URL${NC}"
    echo -e "${GREEN}📊 Health check: http://$ENVIRONMENT_URL/health${NC}"
    echo -e "${GREEN}📈 API endpoint: http://$ENVIRONMENT_URL/api/products${NC}"
else
    echo -e "${YELLOW}⏳ Application may still be starting. Please check:${NC}"
    echo "  eb logs"
    echo "  eb status"
    echo "  eb health"
fi

echo ""
echo -e "${GREEN}🎯 Elastic Beanstalk deployment completed!${NC}"
echo -e "${BLUE}💡 Note: The application uses PostgreSQL installed on the instance.${NC}"
echo -e "${BLUE}   For production, consider using Amazon RDS for better reliability.${NC}"
echo -e "${BLUE}   Monitor your application with: eb logs --all${NC}"
