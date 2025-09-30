# Guía de Inicio Rápido - Aplicación PWA de Gestión de Inventario

## 🚀 Comienza en 5 Minutos

Esta guía te ayudará a poner en funcionamiento la Aplicación PWA de Gestión de Inventario localmente y desplegarla en la nube rápidamente.

## Requisitos Previos

- Node.js 18+ instalado
- PostgreSQL 12+ instalado
- Git instalado
- Cuenta de AWS (para despliegue en la nube)

## Configuración de Desarrollo Local

### 1. Clonar e Instalar
```bash
git clone https://github.com/josecastineiras/inventory.git
cd inventory
npm install
```

### 2. Configurar Base de Datos
```bash
# Crear base de datos
createdb inventory_db

# O usando psql
psql -U postgres -c "CREATE DATABASE inventory_db;"
```

### 3. Configurar Variables de Entorno
```bash
# Copiar plantilla de entorno
cp env.example .env

# Editar con tus credenciales de base de datos
nano .env
```

### 4. Iniciar Aplicación
```bash
npm start
```

### 5. Acceder a la Aplicación
Abre http://localhost en tu navegador

---

## Opciones de Despliegue en la Nube

### Opción 1: Despliegue Rápido con AWS CLI (Recomendado para principiantes)

```bash
# Asegúrate de que AWS CLI esté configurado
aws configure

# Ejecutar el script de despliegue
./scripts/deploy-aws-cli.sh
```

**Tiempo**: 30-60 minutos  
**Costo**: ~$12/mes  
**Complejidad**: Media

### Opción 2: Elastic Beanstalk (Recomendado para producción)

```bash
# Instalar EB CLI
pip install awsebcli

# Ejecutar el script de despliegue
./scripts/deploy-elastic-beanstalk.sh
```

**Tiempo**: 15-30 minutos  
**Costo**: ~$30/mes  
**Complejidad**: Baja

### Opción 3: Despliegue con Docker

```bash
# Construir y ejecutar con Docker Compose
docker-compose up -d
```

**Tiempo**: 5-10 minutos  
**Costo**: Variable  
**Complejidad**: Media

---

## Lo que Obtienes

✅ **PWA completa** con soporte offline  
✅ **Diseño responsivo** que funciona en todos los dispositivos  
✅ **Gestión de inventario en tiempo real**  
✅ **Panel de control con análisis**  
✅ **Capacidades de búsqueda y filtrado**  
✅ **Instalable en dispositivos móviles**  

---

## Solución de Problemas

### Problemas Comunes

**Permiso Denegado en Puerto 80**
```bash
sudo setcap 'cap_net_bind_service=+ep' $(which node)
```

**Conexión a Base de Datos Fallida**
- Verificar que PostgreSQL esté ejecutándose: `systemctl status postgresql`
- Verificar credenciales en el archivo `.env`
- Asegurar que la base de datos existe: `psql -l`

**Aplicación No Inicia**
- Verificar logs: `pm2 logs inventory-app`
- Verificar variables de entorno
- Verificar disponibilidad del puerto: `netstat -tlnp`

### Obtener Ayuda

1. **Verificar logs**: `pm2 logs inventory-app`
2. **Verificar configuración**: Revisar archivo `.env`
3. **Probar conexión a base de datos**: `psql -h localhost -U inventory_user -d inventory_db`
4. **Verificar salud de la aplicación**: `curl http://localhost/health`

---

## Próximos Pasos

### Para Desarrollo
- [ ] Configurar tu IDE con extensiones apropiadas
- [ ] Configurar ESLint y Prettier
- [ ] Configurar framework de pruebas
- [ ] Implementar pipeline CI/CD

### Para Producción
- [ ] Configurar monitoreo (CloudWatch)
- [ ] Configurar certificados SSL
- [ ] Implementar estrategias de respaldo
- [ ] Configurar auto-escalado
- [ ] Agregar escaneo de seguridad

### Para Usuarios Avanzados
- [ ] Implementar arquitectura de microservicios
- [ ] Agregar Redis para caché
- [ ] Configurar colas de mensajes
- [ ] Implementar limitación de velocidad de API
- [ ] Agregar logging comprensivo

---

## Soporte

- 📖 **Documentación**: Revisa `README.md` y `DEPLOYMENT.md`
- 🐛 **Issues**: Crea un issue en el repositorio de GitHub
- 💬 **Discusiones**: Usa GitHub Discussions para preguntas
- 📧 **Contacto**: Contacta al equipo de desarrollo

---

## Contribuir

¡Aceptamos contribuciones! Por favor revisa nuestras guías de contribución:

1. Fork el repositorio
2. Crear una rama de funcionalidad
3. Hacer tus cambios
4. Agregar pruebas si es aplicable
5. Enviar un pull request

---

**¡Feliz programación! 🎉**
