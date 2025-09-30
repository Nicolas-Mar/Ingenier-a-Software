#!/bin/bash

# Hook de pre-construcción para instalar dependencias adicionales
echo "Instalando dependencias adicionales..."

# Instalar PM2 globalmente para gestión de procesos
npm install -g pm2

# Instalar dependencias adicionales del sistema si es necesario
# yum install -y additional-package

echo "Hook de pre-construcción completado exitosamente"
