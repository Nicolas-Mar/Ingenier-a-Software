# Guía de Despliegue en la Nube - Aplicación PWA de Gestión de Inventario

Este documento proporciona estrategias de despliegue comprensivas para la aplicación PWA de Gestión de Inventario en AWS, desde configuración manual hasta despliegues completamente automatizados.

## Tabla de Contenidos

1. [Despliegue Manual en AWS EC2](#1-despliegue-manual-en-aws-ec2)
2. [Despliegue con AWS CLI](#2-despliegue-con-aws-cli)
3. [Despliegue en AWS Elastic Beanstalk](#3-despliegue-en-aws-elastic-beanstalk)
4. [Despliegue con Docker](#4-despliegue-con-docker)
5. [Comparación de Métodos de Despliegue](#5-comparación-de-métodos-de-despliegue)

---

## 1. Despliegue Manual en AWS EC2

### Requisitos Previos
- Cuenta de AWS con acceso a EC2
- Conocimientos básicos de comandos Linux
- Cliente SSH

### Paso 1: Lanzar Instancia EC2

1. **Iniciar sesión en la Consola de AWS**
   - Navegar al Dashboard de EC2
   - Hacer clic en "Launch Instance"

2. **Elegir AMI**
   - Seleccionar "Amazon Linux 2 AMI" (elegible para free tier)
   - Elegir tipo de instancia t2.micro

3. **Configurar Instancia**
   - Nombre de instancia: `inventory-app-server`
   - Security group: Crear nuevo con reglas:
     - SSH (22) desde tu IP
     - HTTP (80) desde cualquier lugar (0.0.0.0/0)
     - HTTPS (443) desde cualquier lugar (0.0.0.0/0)

4. **Lanzar Instancia**
   - Crear o seleccionar par de claves existente
   - Descargar el archivo .pem de forma segura

### Paso 2: Conectarse a la Instancia

```bash
# Hacer el archivo de clave seguro
chmod 400 tu-clave.pem

# Conectarse a la instancia
ssh -i tu-clave.pem ec2-user@tu-ip-instancia
```

### Paso 3: Instalación Manual

```bash
# Actualizar sistema
sudo yum update -y

# Instalar Node.js
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash
source ~/.bashrc
nvm install 18
nvm use 18

# Instalar PostgreSQL
sudo amazon-linux-extras install postgresql13 -y
sudo yum install postgresql-server postgresql-devel -y

# Inicializar PostgreSQL
sudo postgresql-setup initdb
sudo systemctl enable postgresql
sudo systemctl start postgresql

# Crear base de datos y usuario
sudo -u postgres psql
```

En la consola de PostgreSQL:
```sql
CREATE DATABASE inventory_db;
CREATE USER inventory_user WITH PASSWORD 'contraseña_segura';
GRANT ALL PRIVILEGES ON DATABASE inventory_db TO inventory_user;
\q
```

```bash
# Clonar aplicación
git clone https://github.com/josecastineiras/inventory.git
cd inventory

# Instalar dependencias
npm install

# Configurar entorno
cp env.example .env
nano .env
```

Editar archivo `.env`:
```
DB_HOST=localhost
DB_PORT=5432
DB_NAME=inventory_db
DB_USER=inventory_user
DB_PASSWORD=contraseña_segura
NODE_ENV=production
PORT=80
```

```bash
# Instalar PM2 para gestión de procesos
npm install -g pm2

# Iniciar aplicación
sudo pm2 start server.js --name inventory-app

# Configurar PM2 para iniciar al arrancar
pm2 startup
pm2 save

# Configurar firewall
sudo firewall-cmd --permanent --add-port=80/tcp
sudo firewall-cmd --reload
```

### Paso 4: Acceder a la Aplicación
- Abrir navegador y navegar a `http://tu-ip-instancia`
- La aplicación debería estar ejecutándose en el puerto 80

---

## 2. Despliegue con AWS CLI

### Requisitos Previos
- AWS CLI instalado y configurado
- Credenciales de AWS con permisos de EC2

### Paso 1: Crear Script de Despliegue

Crear `deploy.sh`:

```bash
#!/bin/bash

# Configuración
INSTANCE_TYPE="t2.micro"
KEY_NAME="inventory-key"
SECURITY_GROUP="inventory-sg"
AMI_ID="ami-0c02fb55956c7d316"  # Amazon Linux 2

# Crear par de claves
aws ec2 create-key-pair --key-name $KEY_NAME --query 'KeyMaterial' --output text > $KEY_NAME.pem
chmod 400 $KEY_NAME.pem

# Crear security group
aws ec2 create-security-group --group-name $SECURITY_GROUP --description "Security group para aplicación de inventario"
aws ec2 authorize-security-group-ingress --group-name $SECURITY_GROUP --protocol tcp --port 22 --cidr 0.0.0.0/0
aws ec2 authorize-security-group-ingress --group-name $SECURITY_GROUP --protocol tcp --port 80 --cidr 0.0.0.0/0

# Lanzar instancia
INSTANCE_ID=$(aws ec2 run-instances \
  --image-id $AMI_ID \
  --count 1 \
  --instance-type $INSTANCE_TYPE \
  --key-name $KEY_NAME \
  --security-groups $SECURITY_GROUP \
  --user-data file://user-data.sh \
  --query 'Instances[0].InstanceId' \
  --output text)

echo "ID de Instancia: $INSTANCE_ID"

# Esperar a que la instancia esté ejecutándose
aws ec2 wait instance-running --instance-ids $INSTANCE_ID

# Obtener IP pública
PUBLIC_IP=$(aws ec2 describe-instances \
  --instance-ids $INSTANCE_ID \
  --query 'Reservations[0].Instances[0].PublicIpAddress' \
  --output text)

echo "IP Pública: $PUBLIC_IP"
echo "La aplicación estará disponible en: http://$PUBLIC_IP"
```

### Paso 2: Crear Script de Datos de Usuario

Crear `user-data.sh`:

```bash
#!/bin/bash
yum update -y

# Instalar Node.js
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash
source ~/.bashrc
nvm install 18
nvm use 18

# Instalar PostgreSQL
amazon-linux-extras install postgresql13 -y
yum install postgresql-server postgresql-devel -y

# Inicializar PostgreSQL
postgresql-setup initdb
systemctl enable postgresql
systemctl start postgresql

# Crear base de datos
sudo -u postgres psql -c "CREATE DATABASE inventory_db;"
sudo -u postgres psql -c "CREATE USER inventory_user WITH PASSWORD 'contraseña_segura';"
sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE inventory_db TO inventory_user;"

# Clonar y configurar aplicación
cd /home/ec2-user
git clone https://github.com/josecastineiras/inventory.git
cd inventory

# Instalar dependencias
npm install
npm install -g pm2

# Configurar entorno
cat > .env << EOF
DB_HOST=localhost
DB_PORT=5432
DB_NAME=inventory_db
DB_USER=inventory_user
DB_PASSWORD=contraseña_segura
NODE_ENV=production
PORT=80
EOF

# Iniciar aplicación
pm2 start server.js --name inventory-app
pm2 startup
pm2 save

# Configurar firewall
firewall-cmd --permanent --add-port=80/tcp
firewall-cmd --reload
```

### Paso 3: Ejecutar Despliegue

```bash
# Hacer scripts ejecutables
chmod +x deploy.sh user-data.sh

# Ejecutar despliegue
./deploy.sh
```

---

## 3. Despliegue en AWS Elastic Beanstalk

### Requisitos Previos
- AWS CLI configurado
- EB CLI instalado (`pip install awsebcli`)

### Paso 1: Preparar Aplicación para Elastic Beanstalk

Crear `.ebextensions/01-packages.config`:

```yaml
packages:
  yum:
    postgresql-server: []
    postgresql-devel: []
    gcc: []
    make: []
```

Crear `.ebextensions/02-database.config`:

```yaml
container_commands:
  01_setup_postgres:
    command: |
      postgresql-setup initdb
      systemctl enable postgresql
      systemctl start postgresql
      sudo -u postgres psql -c "CREATE DATABASE inventory_db;"
      sudo -u postgres psql -c "CREATE USER inventory_user WITH PASSWORD 'contraseña_segura';"
      sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE inventory_db TO inventory_user;"
```

Crear `Procfile`:

```
web: node server.js
```

### Paso 2: Inicializar Elastic Beanstalk

```bash
# Inicializar aplicación EB
eb init

# Crear entorno
eb create production

# Desplegar aplicación
eb deploy
```

### Paso 3: Configurar Variables de Entorno

```bash
# Establecer variables de entorno
eb setenv DB_HOST=localhost
eb setenv DB_PORT=5432
eb setenv DB_NAME=inventory_db
eb setenv DB_USER=inventory_user
eb setenv DB_PASSWORD=contraseña_segura
eb setenv NODE_ENV=production
eb setenv PORT=80
```

### Paso 4: Abrir Aplicación

```bash
# Abrir aplicación en navegador
eb open
```

---

## 4. Despliegue con Docker

### Paso 1: Crear Dockerfile

```dockerfile
FROM node:18-alpine

# Instalar cliente PostgreSQL
RUN apk add --no-cache postgresql-client

# Establecer directorio de trabajo
WORKDIR /app

# Copiar archivos de paquetes
COPY package*.json ./

# Instalar dependencias
RUN npm ci --only=production

# Copiar código de aplicación
COPY . .

# Exponer puerto
EXPOSE 80

# Iniciar aplicación
CMD ["node", "server.js"]
```

### Paso 2: Crear docker-compose.yml

```yaml
version: '3.8'

services:
  app:
    build: .
    ports:
      - "80:80"
    environment:
      - DB_HOST=db
      - DB_PORT=5432
      - DB_NAME=inventory_db
      - DB_USER=inventory_user
      - DB_PASSWORD=contraseña_segura
      - NODE_ENV=production
      - PORT=80
    depends_on:
      - db

  db:
    image: postgres:13
    environment:
      - POSTGRES_DB=inventory_db
      - POSTGRES_USER=inventory_user
      - POSTGRES_PASSWORD=contraseña_segura
    volumes:
      - postgres_data:/var/lib/postgresql/data

volumes:
  postgres_data:
```

### Paso 3: Desplegar con Docker

```bash
# Construir e iniciar servicios
docker-compose up -d

# Verificar logs
docker-compose logs -f

# Acceder a aplicación
# Abrir navegador en http://localhost
```

---

## 5. Comparación de Métodos de Despliegue

| Método | Complejidad | Automatización | Escalabilidad | Costo | Mantenimiento |
|--------|-------------|----------------|----------------|-------|---------------|
| **EC2 Manual** | Alta | Baja | Manual | Bajo | Alto |
| **AWS CLI** | Media | Media | Manual | Bajo | Media |
| **Elastic Beanstalk** | Baja | Alta | Automática | Medio | Bajo |
| **Docker** | Media | Alta | Manual | Bajo | Media |

### Recomendaciones

- **Desarrollo/Pruebas**: EC2 Manual o Docker
- **Producción (Pequeña)**: AWS CLI con scripts
- **Producción (Mediana-Grande)**: Elastic Beanstalk
- **Microservicios**: Docker con orquestación

### Consejos de Optimización de Costos

1. **Usar Instancias Spot** para cargas de trabajo no críticas
2. **Implementar Auto Scaling** para tráfico variable
3. **Usar RDS** para bases de datos de producción
4. **Habilitar CloudWatch** para monitoreo y optimización
5. **Usar Application Load Balancer** para alta disponibilidad

### Mejores Prácticas de Seguridad

1. **Usar roles IAM** en lugar de claves de acceso
2. **Habilitar VPC** para aislamiento de red
3. **Usar certificados SSL/TLS**
4. **Implementar estrategias de respaldo** apropiadas
5. **Actualizaciones de seguridad** regulares

---

## Solución de Problemas

### Problemas Comunes

1. **Permiso Denegado en Puerto 80**
   ```bash
   sudo setcap 'cap_net_bind_service=+ep' $(which node)
   ```

2. **Problemas de Conexión a Base de Datos**
   - Verificar estado del servicio PostgreSQL
   - Verificar parámetros de conexión
   - Verificar reglas de firewall

3. **Aplicación No Inicia**
   - Verificar logs de PM2: `pm2 logs`
   - Verificar variables de entorno
   - Verificar disponibilidad del puerto

### Monitoreo

```bash
# Verificar estado de aplicación
pm2 status
pm2 logs inventory-app

# Verificar recursos del sistema
htop
df -h
free -h

# Verificar conexiones de red
netstat -tlnp
```

---

## Próximos Pasos

1. **Implementar CI/CD** con GitHub Actions
2. **Agregar monitoreo** con CloudWatch
3. **Implementar estrategias de respaldo**
4. **Agregar certificados SSL**
5. **Escalar horizontalmente** con balanceadores de carga

Para preguntas o problemas, por favor consulta el archivo README.md principal o crea un issue en el repositorio.