#!/bin/bash

# AWS CLI Deployment Script for Inventory Management PWA
# This script automates the deployment of the application to AWS EC2

set -e  # Exit on any error

# Configuration
INSTANCE_TYPE="t2.micro"
KEY_NAME="inventory-key-$(date +%s)"
SECURITY_GROUP="inventory-sg-$(date +%s)"
AMI_ID="ami-0c02fb55956c7d316"  # Amazon Linux 2
REGION="us-east-1"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}🚀 Starting AWS CLI Deployment for Inventory Management PWA${NC}"

# Check if AWS CLI is installed and configured
if ! command -v aws &> /dev/null; then
    echo -e "${RED}❌ AWS CLI is not installed. Please install it first.${NC}"
    exit 1
fi

# Check AWS credentials
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}❌ AWS credentials not configured. Please run 'aws configure' first.${NC}"
    exit 1
fi

echo -e "${YELLOW}📋 Configuration:${NC}"
echo "  Instance Type: $INSTANCE_TYPE"
echo "  Key Name: $KEY_NAME"
echo "  Security Group: $SECURITY_GROUP"
echo "  AMI ID: $AMI_ID"
echo "  Region: $REGION"
echo ""

# Create key pair
echo -e "${YELLOW}🔑 Creating key pair...${NC}"
aws ec2 create-key-pair --key-name $KEY_NAME --query 'KeyMaterial' --output text > ${KEY_NAME}.pem
chmod 400 ${KEY_NAME}.pem
echo -e "${GREEN}✅ Key pair created: ${KEY_NAME}.pem${NC}"

# Create security group
echo -e "${YELLOW}🛡️ Creating security group...${NC}"
SECURITY_GROUP_ID=$(aws ec2 create-security-group \
    --group-name $SECURITY_GROUP \
    --description "Security group for inventory app" \
    --query 'GroupId' \
    --output text)

# Add security group rules
aws ec2 authorize-security-group-ingress \
    --group-id $SECURITY_GROUP_ID \
    --protocol tcp \
    --port 22 \
    --cidr 0.0.0.0/0

aws ec2 authorize-security-group-ingress \
    --group-id $SECURITY_GROUP_ID \
    --protocol tcp \
    --port 80 \
    --cidr 0.0.0.0/0

aws ec2 authorize-security-group-ingress \
    --group-id $SECURITY_GROUP_ID \
    --protocol tcp \
    --port 443 \
    --cidr 0.0.0.0/0

echo -e "${GREEN}✅ Security group created: $SECURITY_GROUP_ID${NC}"

# Create user data script
echo -e "${YELLOW}📝 Creating user data script...${NC}"
cat > user-data.sh << 'EOF'
#!/bin/bash
yum update -y

# Install Node.js using NVM
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash
source ~/.bashrc
nvm install 18
nvm use 18
nvm alias default 18

# Install PostgreSQL
amazon-linux-extras install postgresql13 -y
yum install postgresql-server postgresql-devel gcc make -y

# Initialize PostgreSQL
postgresql-setup initdb
systemctl enable postgresql
systemctl start postgresql

# Wait for PostgreSQL to start
sleep 10

# Create database and user
sudo -u postgres psql -c "CREATE DATABASE inventory_db;"
sudo -u postgres psql -c "CREATE USER inventory_user WITH PASSWORD 'secure_password_123';"
sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE inventory_db TO inventory_user;"
sudo -u postgres psql -c "ALTER USER inventory_user CREATEDB;"

# Clone and setup application
cd /home/ec2-user
git clone https://github.com/josecastineiras/inventory.git
cd inventory

# Install dependencies
npm install
npm install -g pm2

# Configure environment
cat > .env << 'ENVEOF'
DB_HOST=localhost
DB_PORT=5432
DB_NAME=inventory_db
DB_USER=inventory_user
DB_PASSWORD=secure_password_123
NODE_ENV=production
PORT=80
ENVEOF

# Start application
pm2 start server.js --name inventory-app
pm2 startup
pm2 save

# Configure firewall
firewall-cmd --permanent --add-port=80/tcp
firewall-cmd --permanent --add-port=443/tcp
firewall-cmd --reload

# Create a simple health check script
cat > /home/ec2-user/health-check.sh << 'HEALTHEOF'
#!/bin/bash
curl -f http://localhost/health || exit 1
HEALTHEOF
chmod +x /home/ec2-user/health-check.sh

echo "Deployment completed at $(date)" > /home/ec2-user/deployment.log
EOF

# Launch instance
echo -e "${YELLOW}🚀 Launching EC2 instance...${NC}"
INSTANCE_ID=$(aws ec2 run-instances \
    --image-id $AMI_ID \
    --count 1 \
    --instance-type $INSTANCE_TYPE \
    --key-name $KEY_NAME \
    --security-group-ids $SECURITY_GROUP_ID \
    --user-data file://user-data.sh \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=inventory-app},{Key=Project,Value=inventory-pwa}]' \
    --query 'Instances[0].InstanceId' \
    --output text)

echo -e "${GREEN}✅ Instance launched: $INSTANCE_ID${NC}"

# Wait for instance to be running
echo -e "${YELLOW}⏳ Waiting for instance to be running...${NC}"
aws ec2 wait instance-running --instance-ids $INSTANCE_ID

# Get public IP
PUBLIC_IP=$(aws ec2 describe-instances \
    --instance-ids $INSTANCE_ID \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)

echo -e "${GREEN}✅ Instance is running!${NC}"
echo ""
echo -e "${GREEN}🎉 Deployment Summary:${NC}"
echo "  Instance ID: $INSTANCE_ID"
echo "  Public IP: $PUBLIC_IP"
echo "  Key File: ${KEY_NAME}.pem"
echo "  Security Group: $SECURITY_GROUP_ID"
echo ""
echo -e "${YELLOW}⏳ Waiting for application to start (this may take 2-3 minutes)...${NC}"

# Wait for application to start
sleep 120

# Test application
echo -e "${YELLOW}🔍 Testing application...${NC}"
if curl -f http://$PUBLIC_IP/health &> /dev/null; then
    echo -e "${GREEN}✅ Application is running successfully!${NC}"
    echo ""
    echo -e "${GREEN}🌐 Access your application at: http://$PUBLIC_IP${NC}"
    echo ""
    echo -e "${YELLOW}📋 Connection details:${NC}"
    echo "  SSH: ssh -i ${KEY_NAME}.pem ec2-user@$PUBLIC_IP"
    echo "  Web: http://$PUBLIC_IP"
    echo ""
    echo -e "${YELLOW}📝 Useful commands:${NC}"
    echo "  Check app status: ssh -i ${KEY_NAME}.pem ec2-user@$PUBLIC_IP 'pm2 status'"
    echo "  View logs: ssh -i ${KEY_NAME}.pem ec2-user@$PUBLIC_IP 'pm2 logs inventory-app'"
    echo "  Restart app: ssh -i ${KEY_NAME}.pem ec2-user@$PUBLIC_IP 'pm2 restart inventory-app'"
else
    echo -e "${RED}❌ Application health check failed. Please check the logs:${NC}"
    echo "  ssh -i ${KEY_NAME}.pem ec2-user@$PUBLIC_IP 'pm2 logs inventory-app'"
fi

# Cleanup user data script
rm -f user-data.sh

echo ""
echo -e "${GREEN}🎯 Deployment completed!${NC}"
echo -e "${YELLOW}💡 Tip: Keep your key file (${KEY_NAME}.pem) secure and don't commit it to version control.${NC}"
