#!/bin/bash

# Script de prueba para verificar que todo esté listo para el despliegue
# Este script verifica que todas las herramientas y configuraciones estén correctas

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🔍 Verificando preparación para despliegue...${NC}"
echo ""

# Verificar que estamos en el directorio correcto
if [ ! -f "package.json" ] || [ ! -f "server.js" ]; then
    echo -e "${RED}❌ Error: No estás en el directorio correcto del proyecto${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Directorio del proyecto correcto${NC}"

# Verificar AWS CLI
if ! command -v aws &> /dev/null; then
    echo -e "${RED}❌ AWS CLI no está instalado${NC}"
    exit 1
fi
echo -e "${GREEN}✅ AWS CLI instalado${NC}"

# Verificar EB CLI
export PATH="/Users/lessrengifo/Library/Python/3.9/bin:$PATH"
if ! command -v eb &> /dev/null; then
    echo -e "${RED}❌ EB CLI no está instalado${NC}"
    exit 1
fi
echo -e "${GREEN}✅ EB CLI instalado${NC}"

# Verificar credenciales AWS
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${YELLOW}⚠️  AWS credentials no configuradas${NC}"
    echo -e "${YELLOW}   Necesitas configurar tus credenciales AWS${NC}"
    echo -e "${YELLOW}   Edita el archivo ~/.aws/credentials${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Credenciales AWS configuradas${NC}"

# Verificar archivos de configuración
if [ ! -d ".ebextensions" ]; then
    echo -e "${RED}❌ Directorio .ebextensions no encontrado${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Archivos .ebextensions presentes${NC}"

if [ ! -d ".platform" ]; then
    echo -e "${RED}❌ Directorio .platform no encontrado${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Archivos .platform presentes${NC}"

# Verificar archivos específicos
required_files=(
    ".ebextensions/01-packages.config"
    ".ebextensions/02-database.config"
    ".ebextensions/03-nodejs.config"
    ".ebextensions/04-security.config"
    ".platform/nginx/conf.d/custom.conf"
    ".platform/hooks/prebuild/01_install_dependencies.sh"
    "Procfile"
    "package.json"
    "server.js"
)

for file in "${required_files[@]}"; do
    if [ ! -f "$file" ]; then
        echo -e "${RED}❌ Archivo requerido no encontrado: $file${NC}"
        exit 1
    fi
done
echo -e "${GREEN}✅ Todos los archivos requeridos presentes${NC}"

# Verificar que el script de despliegue sea ejecutable
if [ ! -x "scripts/deploy-elastic-beanstalk.sh" ]; then
    echo -e "${YELLOW}⚠️  Haciendo el script de despliegue ejecutable...${NC}"
    chmod +x scripts/deploy-elastic-beanstalk.sh
fi
echo -e "${GREEN}✅ Script de despliegue ejecutable${NC}"

# Verificar dependencias de Node.js
if [ ! -f "package-lock.json" ] && [ ! -d "node_modules" ]; then
    echo -e "${YELLOW}⚠️  Instalando dependencias de Node.js...${NC}"
    npm install
fi
echo -e "${GREEN}✅ Dependencias de Node.js listas${NC}"

echo ""
echo -e "${GREEN}🎉 ¡Todo está listo para el despliegue!${NC}"
echo ""
echo -e "${BLUE}📋 Próximos pasos:${NC}"
echo "1. Ejecutar: ./scripts/deploy-elastic-beanstalk.sh"
echo "2. Esperar a que se complete el despliegue"
echo "3. Verificar la URL de tu aplicación"
echo ""
echo -e "${YELLOW}💡 Tip: El despliegue puede tomar 5-10 minutos${NC}"
