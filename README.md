# Aplicación PWA de Gestión de Inventario

Una Aplicación Web Progresiva para gestión de inventario construida con Node.js, Express, React y PostgreSQL.

## Características

- 📦 **Gestión de Productos**: Agregar, editar, eliminar y ver productos
- 📊 **Panel de Control**: Estadísticas y análisis en tiempo real
- 🔍 **Búsqueda y Filtros**: Buscar productos por nombre/descripción y filtrar por categoría
- 📱 **Soporte PWA**: Instalable como aplicación móvil con capacidades offline
- 🎨 **UI Moderna**: Diseño responsivo con Tailwind CSS
- 🚀 **Listo para la Nube**: Preparado para múltiples estrategias de despliegue

## Stack Tecnológico

- **Backend**: Node.js, Express.js
- **Base de Datos**: PostgreSQL
- **Frontend**: React (CDN), Tailwind CSS
- **PWA**: Service Worker, Web App Manifest
- **Despliegue**: AWS EC2, Elastic Beanstalk, Docker

## Requisitos Previos

- Node.js (v14 o superior)
- PostgreSQL (v12 o superior)
- npm o yarn

## Instalación

1. **Clonar el repositorio**
   ```bash
   git clone https://github.com/josecastineiras/inventory.git
   cd inventory
   ```

2. **Instalar dependencias**
   ```bash
   npm install
   ```

3. **Configurar base de datos PostgreSQL**
   ```bash
   # Crear base de datos
   createdb inventory_db
   
   # O usando psql
   psql -U postgres -c "CREATE DATABASE inventory_db;"
   ```

4. **Configurar variables de entorno**
   ```bash
   cp env.example .env
   ```
   
   Editar el archivo `.env` con tus credenciales de base de datos:
   ```
   DB_HOST=localhost
   DB_PORT=5432
   DB_NAME=inventory_db
   DB_USER=tu_usuario
   DB_PASSWORD=tu_contraseña
   NODE_ENV=development
   PORT=80
   ```

5. **Iniciar la aplicación**
   ```bash
   npm start
   ```

6. **Acceder a la aplicación**
   Abre tu navegador y ve a `http://localhost`

## Endpoints de la API

- `GET /api/products` - Obtener todos los productos
- `GET /api/products/:id` - Obtener producto por ID
- `POST /api/products` - Crear nuevo producto
- `PUT /api/products/:id` - Actualizar producto
- `DELETE /api/products/:id` - Eliminar producto
- `GET /api/stats` - Obtener estadísticas del panel de control

## Opciones de Despliegue

Esta aplicación soporta múltiples estrategias de despliegue:

### 1. Despliegue Manual en AWS EC2
- Configuración manual del servidor
- Proceso de instalación paso a paso
- Scripts de datos de usuario para automatización

### 2. Despliegue con AWS CLI
- Creación automatizada de instancias EC2
- Enfoque de Infraestructura como Código
- Scripts de despliegue desde línea de comandos

### 3. AWS Elastic Beanstalk
- Despliegue de Plataforma como Servicio
- Escalado automático y balanceador de carga
- Despliegues sin tiempo de inactividad

### 4. Despliegue con Docker
- Aplicación containerizada
- Despliegue consistente entre entornos
- Escalado y gestión fáciles

## Desarrollo

### Ejecutar en Modo de Desarrollo
```bash
npm run dev
```

### Esquema de Base de Datos
La aplicación usa el siguiente esquema de PostgreSQL:

```sql
CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    category VARCHAR(100) NOT NULL,
    quantity INTEGER NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

## Características PWA

- **Soporte Offline**: Funciona sin conexión a internet
- **Instalable**: Se puede instalar en dispositivos móviles
- **Responsivo**: Optimizado para todos los tamaños de pantalla
- **Carga Rápida**: Recursos en caché para acceso rápido

## Consideraciones de Seguridad

- Validación de entrada en todos los endpoints de la API
- Prevención de inyección SQL con consultas parametrizadas
- Configuración CORS para solicitudes cross-origin
- Gestión de variables de entorno para datos sensibles

## Monitoreo y Logging

- Logs de aplicación con timestamps
- Manejo de errores y reportes
- Capacidades de monitoreo de rendimiento
- Endpoints de verificación de salud

## Contribuir

1. Fork el repositorio
2. Crear una rama de funcionalidad
3. Hacer tus cambios
4. Agregar pruebas si es aplicable
5. Enviar un pull request

## Licencia

Este proyecto está licenciado bajo la Licencia ISC - ver el archivo LICENSE para detalles.

## Soporte

Para soporte y preguntas, por favor abre un issue en el repositorio de GitHub.

## Changelog

### v1.0.0
- Lanzamiento inicial
- Operaciones CRUD básicas
- Funcionalidad PWA
- Integración con PostgreSQL
- Listo para despliegue en la nube
