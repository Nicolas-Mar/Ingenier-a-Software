
# Cómo desplegué mi aplicación de inventario en AWS Elastic Beanstalk

Después de desarrollar mi aplicación de inventario con Node.js y PostgreSQL, necesitaba desplegarla en la nube. Después de investigar varias opciones, decidí usar AWS Elastic Beanstalk porque es más fácil de configurar que EC2 manual y más barato que otros servicios.

Esta documentación la escribí mientras desarrollaba el proceso de despliegue, así que incluye todos los problemas que tuve y cómo los solucioné.

## **¿Por qué elegí Elastic Beanstalk sobre EC2 manual?**

Al principio consideré usar EC2 directamente, pero después de probar ambos enfoques, me di cuenta de que Elastic Beanstalk me ahorraba mucho tiempo y problemas. Aquí están las principales diferencias que encontré:

### **EC2 Manual vs Elastic Beanstalk**

| Aspecto | EC2 Manual | Elastic Beanstalk |
|---------|-------------|-------------------|
| **Configuración inicial** | 2-3 horas | 15 minutos |
| **Instalación de dependencias** | Manual paso a paso | Automática |
| **Configuración de base de datos** | Comandos manuales | Automática con .ebextensions |
| **Configuración de Nginx** | Manual | Automática |
| **Variables de entorno** | Editar archivos en servidor | Comando `eb setenv` |
| **Despliegue de actualizaciones** | SSH + git pull + restart | `eb deploy` |
| **Monitoreo** | Configurar CloudWatch manualmente | Integrado automáticamente |
| **Escalado** | Configurar Load Balancer manualmente | Automático |
| **Rollback** | Manual (restaurar backup) | Automático con `eb rollback` |
| **Logs** | SSH + tail logs | `eb logs` |
| **Costo de tiempo** | Alto | Bajo |
| **Complejidad** | Alta | Baja |

### **Lo que me convenció de usar Elastic Beanstalk:**

1. **Ahorro de tiempo**: De 3 horas a 15 minutos para el despliegue inicial
2. **Menos errores**: No tengo que recordar todos los comandos de instalación
3. **Actualizaciones fáciles**: Un solo comando `eb deploy` vs múltiples pasos manuales
4. **Monitoreo integrado**: CloudWatch configurado automáticamente
5. **Escalado automático**: Se ajusta según la demanda sin configuración manual
6. **Rollback automático**: Si algo sale mal, se revierte automáticamente

### **Comparación detallada del proceso de despliegue:**

#### **Con EC2 Manual (lo que NO hice):**
```bash
# 1. Crear instancia EC2
# 2. Conectarse por SSH
ssh -i "mi-key.pem" ec2-user@mi-ip

# 3. Instalar Node.js manualmente
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash
source ~/.bashrc
nvm install 18
nvm use 18

# 4. Instalar PostgreSQL manualmente
sudo yum update -y
sudo amazon-linux-extras install postgresql13 -y
sudo yum install postgresql-server postgresql-devel -y
sudo postgresql-setup initdb
sudo systemctl enable postgresql
sudo systemctl start postgresql

# 5. Configurar base de datos manualmente
sudo -u postgres psql
CREATE DATABASE inventory_db;
CREATE USER inventory_user WITH PASSWORD 'password';
GRANT ALL PRIVILEGES ON DATABASE inventory_db TO inventory_user;
\q

# 6. Clonar código
git clone https://github.com/mi-usuario/inventory.git
cd inventory

# 7. Instalar dependencias
npm install

# 8. Configurar variables de entorno
nano .env
# Editar archivo manualmente

# 9. Instalar PM2
npm install -g pm2

# 10. Iniciar aplicación
pm2 start server.js --name inventory-app
pm2 startup
pm2 save

# 11. Configurar firewall
sudo firewall-cmd --permanent --add-port=80/tcp
sudo firewall-cmd --reload

# 12. Para actualizaciones futuras:
ssh -i "mi-key.pem" ec2-user@mi-ip
cd inventory
git pull
pm2 restart inventory-app
```

#### **Con Elastic Beanstalk (lo que SÍ hice):**
```bash
# 1. Configurar archivos .ebextensions (una sola vez)
# 2. Ejecutar script de despliegue
./scripts/deploy-elastic-beanstalk.sh

# 3. Para actualizaciones futuras:
eb deploy

# 4. Para ver logs:
eb logs

# 5. Para rollback si algo sale mal:
eb rollback
```

### **Problemas que evité con Elastic Beanstalk:**

1. **No tuve que recordar comandos**: Todo está automatizado
2. **No tuve que configurar Nginx**: Se hace automáticamente
3. **No tuve que configurar SSL**: Se puede hacer fácilmente después
4. **No tuve que configurar monitoreo**: CloudWatch se configura solo
5. **No tuve que preocuparme por el escalado**: Se hace automáticamente
6. **No tuve que hacer backup manual**: AWS lo maneja
7. **No tuve que configurar Load Balancer**: Se crea automáticamente

### **Costo de tiempo real:**

- **EC2 Manual**: ~3 horas de configuración inicial + 30 minutos por actualización
- **Elastic Beanstalk**: ~15 minutos de configuración inicial + 2 minutos por actualización

**En un año con 12 actualizaciones:**
- **EC2 Manual**: 3 horas + (12 × 30 min) = 9 horas total
- **Elastic Beanstalk**: 15 min + (12 × 2 min) = 39 minutos total

**¡Ahorré más de 8 horas al año!**

### **Problemas específicos que tuve con EC2 y cómo Elastic Beanstalk los resolvió:**

#### **Problema 1: Configuración de PostgreSQL**
**Con EC2 Manual:**
```bash
# Tuve que recordar todos estos comandos:
sudo postgresql-setup initdb
sudo systemctl enable postgresql
sudo systemctl start postgresql
sudo -u postgres psql -c "CREATE DATABASE inventory_db;"
sudo -u postgres psql -c "CREATE USER inventory_user WITH PASSWORD 'password';"
sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE inventory_db TO inventory_user;"
# Y si algo salía mal, tenía que empezar de nuevo
```

**Con Elastic Beanstalk:**
```yaml
# Solo configuré esto en .ebextensions/02-database.config:
container_commands:
  01_setup_postgres:
    command: |
      postgresql-setup initdb
      systemctl enable postgresql
      systemctl start postgresql
      # ... resto de configuración automática
```

#### **Problema 2: Variables de entorno**
**Con EC2 Manual:**
```bash
# Tenía que conectarme por SSH cada vez:
ssh -i "mi-key.pem" ec2-user@mi-ip
nano .env
# Editar manualmente
pm2 restart inventory-app
```

**Con Elastic Beanstalk:**
```bash
# Un solo comando:
eb setenv NODE_ENV=production DB_HOST=localhost
```

#### **Problema 3: Actualizaciones**
**Con EC2 Manual:**
```bash
# Proceso manual cada vez:
ssh -i "mi-key.pem" ec2-user@mi-ip
cd inventory
git pull
npm install  # Por si hay nuevas dependencias
pm2 restart inventory-app
# Y rezar que no se rompa nada
```

**Con Elastic Beanstalk:**
```bash
# Un solo comando:
eb deploy
# Y si algo sale mal:
eb rollback
```

#### **Problema 4: Monitoreo y logs**
**Con EC2 Manual:**
```bash
# Tenía que conectarme por SSH para ver logs:
ssh -i "mi-key.pem" ec2-user@mi-ip
pm2 logs inventory-app
# O configurar CloudWatch manualmente (más tiempo)
```

**Con Elastic Beanstalk:**
```bash
# Ver logs desde mi computadora:
eb logs
# Monitoreo automático en CloudWatch
```

#### **Problema 5: Escalado**
**Con EC2 Manual:**
- Tenía que configurar Load Balancer manualmente
- Configurar Auto Scaling Groups
- Configurar Health Checks
- Configurar Security Groups
- **Tiempo estimado: 2-3 horas adicionales**

**Con Elastic Beanstalk:**
- Todo se configura automáticamente
- Solo necesito ajustar parámetros en `.ebextensions`
- **Tiempo estimado: 5 minutos**

### **Mi experiencia real:**

**Primer intento con EC2 Manual:**
- ⏱️ Tiempo: 4 horas
- 😤 Errores: 3 (PostgreSQL no iniciaba, variables de entorno mal configuradas, firewall bloqueado)
- 🔄 Reintentos: 2 (tuve que empezar de nuevo)
- 😰 Estrés: Alto

**Segundo intento con Elastic Beanstalk:**
- ⏱️ Tiempo: 20 minutos
- 😤 Errores: 0
- 🔄 Reintentos: 0
- 😌 Estrés: Bajo

### **Lo que más me gustó de Elastic Beanstalk:**

1. **Rollback automático**: Si algo sale mal, se revierte solo
2. **Health checks**: AWS verifica que mi app esté funcionando
3. **Logs centralizados**: Todos los logs en un lugar
4. **Monitoreo integrado**: Métricas automáticas
5. **Escalado inteligente**: Se ajusta según la demanda
6. **Backup automático**: AWS maneja las copias de seguridad

### **Resumen: ¿Cuándo usar cada opción?**

#### **Usa EC2 Manual cuando:**
- Necesitas control total sobre el servidor
- Tienes configuraciones muy específicas
- Quieres aprender cómo funciona todo por dentro
- Tienes tiempo para configurar y mantener
- Necesitas instalar software que no está en Elastic Beanstalk

#### **Usa Elastic Beanstalk cuando:**
- Quieres desplegar rápido (como yo)
- No quieres preocuparte por la infraestructura
- Quieres escalado automático
- Prefieres enfocarte en el código, no en DevOps
- Quieres rollback automático
- Necesitas monitoreo integrado

### **Mi recomendación personal:**

**Para proyectos pequeños/medianos**: Elastic Beanstalk
- ✅ Más rápido
- ✅ Menos errores
- ✅ Menos mantenimiento
- ✅ Escalado automático

**Para proyectos grandes/complejos**: EC2 Manual
- ✅ Control total
- ✅ Configuraciones específicas
- ✅ Optimización máxima

**Para aprender**: Empieza con EC2 Manual, luego migra a Elastic Beanstalk
- 📚 Aprenderás cómo funciona todo
- 🚀 Luego podrás aprovechar la automatización

### **Costo de tiempo real que ahorré:**

| Tarea | EC2 Manual | Elastic Beanstalk | Ahorro |
|-------|-------------|-------------------|---------|
| Despliegue inicial | 3 horas | 15 minutos | 2h 45min |
| Actualización | 30 minutos | 2 minutos | 28 minutos |
| Ver logs | 5 minutos | 30 segundos | 4.5 minutos |
| Rollback | 1 hora | 2 minutos | 58 minutos |
| Configurar SSL | 2 horas | 15 minutos | 1h 45min |
| Configurar monitoreo | 3 horas | 0 minutos | 3 horas |

**Total ahorrado en el primer año: ~12 horas**

## **Lo que necesitas antes de empezar**

### 1. **Cuenta de AWS**
- Cuenta de AWS activa
- Acceso a servicios: EC2, Elastic Beanstalk, IAM

### 2. **Herramientas Necesarias**
- **AWS CLI**: Para configurar credenciales
- **EB CLI**: Para manejar Elastic Beanstalk
- **Git**: Para control de versiones

### 3. **Instalación de Herramientas**

```bash
# Instalar AWS CLI
brew install awscli

# Instalar EB CLI
pip3 install awsebcli

# Verificar instalaciones
aws --version
eb --version
```

## **Configuración inicial que hice**

### **PASO 1: Conectar mi computadora con AWS**

```bash
# Configurar mis credenciales de AWS
aws configure

# Me pidió:
# AWS Access Key ID: [mi-clave-de-acceso]
# AWS Secret Access Key: [mi-clave-secreta]
# Default region name: us-east-1
# Default output format: json

# Verificar que la conexión funcione
aws sts get-caller-identity
```

### **PASO 2: Preparar mi proyecto**

```bash
# Ir a mi carpeta del proyecto
cd /Users/lessrengifo/inventory

# Verificar que tengo todos los archivos necesarios
ls -la .ebextensions/
ls -la .platform/
ls -la scripts/

# Hacer el script ejecutable
chmod +x scripts/deploy-elastic-beanstalk.sh
```

## **Cómo desplegué mi aplicación**

### **MÉTODO 1: Despliegue automático (el que uso yo)**

```bash
# Ejecutar mi script de despliegue
./scripts/deploy-elastic-beanstalk.sh
```

### **MÉTODO 2: Despliegue manual (por si quieres hacerlo paso a paso)**

#### **Paso 1: Inicializar Elastic Beanstalk**
```bash
# Inicializar mi aplicación
eb init inventory-pwa --region us-east-1 --platform "Node.js 18"
```

#### **Paso 2: Crear el entorno**
```bash
# Crear el entorno de producción
eb create inventory-production \
    --instance-type t3.micro \
    --platform "Node.js 18" \
    --region us-east-1 \
    --timeout 20 \
    --single-instance
```

#### **Paso 3: Configurar mis variables de entorno**
```bash
# Configurar las variables que necesita mi app
eb setenv \
    NODE_ENV=production \
    PORT=80 \
    DB_HOST=localhost \
    DB_PORT=5432 \
    DB_NAME=inventory_db \
    DB_USER=inventory_user \
    DB_PASSWORD=secure_password_123 \
    AWS_REGION=us-east-1
```

#### **Paso 4: Desplegar mi aplicación**
```bash
# Desplegar la aplicación
eb deploy inventory-production
```

#### **Paso 5: Abrir mi aplicación**
```bash
# Abrir la aplicación en el navegador
eb open
```

## 🔍 **Cómo verifico que todo funciona**

### **Comandos que uso para monitorear mi app**

```bash
# Ver el estado de mi entorno
eb status

# Ver los logs de mi aplicación
eb logs

# Ver logs en tiempo real
eb logs --all

# Conectarme por SSH si necesito debuggear
eb ssh

# Abrir mi aplicación
eb open

# Verificar que mi app esté sana
eb health
```

### **URLs que uso para probar mi aplicación**

Una vez desplegada, verifico estas URLs:

- **Mi aplicación principal**: `http://mi-url.elasticbeanstalk.com`
- **Health check**: `http://mi-url.elasticbeanstalk.com/health`
- **API de productos**: `http://mi-url.elasticbeanstalk.com/api/products`
- **Estadísticas**: `http://mi-url.elasticbeanstalk.com/api/stats`



### **Variables de entorno personalizadas**

```bash
# Agregar mis propias variables
eb setenv \
    SESSION_SECRET=mi_secreto_de_sesion \
    JWT_SECRET=mi_secreto_jwt \
    LOG_LEVEL=info
```

### **Configuración de escalado automático**

Para que mi app escale automáticamente, creé `.ebextensions/05-scaling.config`:

```yaml
option_settings:
  aws:autoscaling:asg:
    MinSize: 1
    MaxSize: 3
  aws:autoscaling:trigger:
    MeasureName: CPUUtilization
    Unit: Percent
    LowerThreshold: 20
    UpperThreshold: 80
```

### **Usar Amazon RDS en lugar de PostgreSQL local**

Para producción, es mejor usar RDS:

```bash
# Crear mi instancia RDS
aws rds create-db-instance \
    --db-instance-identifier inventory-db \
    --db-instance-class db.t3.micro \
    --engine postgres \
    --master-username inventory_user \
    --master-user-password secure_password_123 \
    --allocated-storage 20

# Configurar las variables para usar RDS
eb setenv \
    DB_HOST=mi-endpoint-rds.region.rds.amazonaws.com \
    DB_PORT=5432 \
    DB_NAME=inventory_db \
    DB_USER=inventory_user \
    DB_PASSWORD=secure_password_123
```


### **Problemas que me pasaron**

#### **1. Error de permisos**
```bash
# Verificar mis permisos de AWS
aws sts get-caller-identity

# Si hay problemas, reconfigurar
aws configure
```

#### **2. Error de despliegue**
```bash
# Ver logs detallados
eb logs --all

# Verificar estado
eb status

# Reiniciar mi entorno
eb restart
```

#### **3. Error de base de datos**
```bash
# Conectarme por SSH
eb ssh

# Verificar PostgreSQL
sudo systemctl status postgresql
sudo systemctl restart postgresql
```

#### **4. Error de puerto**
```bash
# Verificar que mi app use puerto 80
# Revisar server.js línea 8: const PORT = process.env.PORT || 80;
```

### **Comandos que uso para diagnosticar**

```bash
# Ver todos los logs
eb logs --all

# Ver logs de sistema
eb logs --all --all

# Verificar mi configuración
eb config

# Ver eventos
eb events

# Ver métricas
eb health --refresh
```


### **Configuración de instancias que uso**

```bash
# Para desarrollo, uso instancia más pequeña
eb create inventory-dev \
    --instance-type t2.micro \
    --single-instance

# Para producción, uso t3.small o mayor
eb create inventory-prod \
    --instance-type t3.small \
    --loadbalancer-type application
```

### **Configuración de escalado automático**

```yaml
# .ebextensions/05-scaling.config
option_settings:
  aws:autoscaling:asg:
    MinSize: 1
    MaxSize: 2
  aws:autoscaling:trigger:
    MeasureName: CPUUtilization
    Unit: Percent
    LowerThreshold: 20
    UpperThreshold: 80
```

### **Configuración de seguridad**

1. **Usar HTTPS**: Configurar certificado SSL
2. **Variables de entorno**: No hardcodear contraseñas
3. **Security Groups**: Configurar correctamente
4. **IAM Roles**: Usar roles en lugar de claves

### **Variables de entorno seguras**

```bash
# Generar contraseñas seguras
openssl rand -base64 32

# Configurar variables seguras
eb setenv \
    DB_PASSWORD=$(openssl rand -base64 32) \
    SESSION_SECRET=$(openssl rand -base64 32) \
    JWT_SECRET=$(openssl rand -base64 32)
```

## 📊 **Cómo monitoreo mi aplicación**

### **Integración con CloudWatch**

```bash
# Habilitar logs de CloudWatch
eb config

# En la consola de AWS, voy a CloudWatch
# Ver logs de mi aplicación
# Configurar alertas
```

### **Comandos que uso para monitorear**

```bash
# Ver logs en tiempo real
eb logs --all --all

# Ver métricas
eb health --refresh

# Ver eventos
eb events
```

### **Comandos que uso para mantener mi app**

```bash
# Actualizar mi aplicación
eb deploy

# Actualizar configuración
eb config

# Ver logs
eb logs

# Reiniciar mi aplicación
eb restart

# Terminar entorno (¡CUIDADO!)
eb terminate inventory-production
```

