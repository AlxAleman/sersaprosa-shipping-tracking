# Sersaprosa — Módulo de Gestión de Envíos y Rastreo (Logística)

Sistema de rastreo de paquetes con backend en **NestJS + TypeScript**, frontend en **Vue 3 + Vite** y base de datos **PostgreSQL**.

## Índice

- [Descripción](#descripción)
- [Arquitectura](#arquitectura)
- [Instalación y ejecución](#instalación-y-ejecución)
- [Credenciales de prueba](#credenciales-de-prueba)
- [Decisiones de diseño](#decisiones-de-diseño)
- [Modelo de datos](#modelo-de-datos)
- [Seguridad](#seguridad)

---

## Descripción

Permite registrar paquetes, asignarles repartidor/vehículo, hacer avanzar su estado (`REGISTRADO → EN_SUCURSAL → EN_TRANSITO → ENTREGADO`, o `CANCELADO`) y consultar públicamente su historial de rastreo por número de tracking.

## Arquitectura

```
/backend    NestJS + TypeScript + TypeORM (API REST protegida con JWT)
/frontend   Vue 3 + Vite + TypeScript + Pinia (vista de rastreo)
/database   DDL, triggers, queries optimizadas y seed en SQL puro
/docs       Diagrama entidad-relación
```

El esquema de base de datos se gestiona con **SQL puro** (`/database`), no con `synchronize` de TypeORM — las entidades de TypeORM son solo el mapeo objeto-relacional sobre un esquema que ya existe.

```
Frontend (Vue) ──HTTP/JSON──▶ Backend (NestJS) ──TypeORM──▶ PostgreSQL
                                    │                            │
                              JWT Guard + DTOs           Triggers + índices
```

## Instalación y ejecución

### Opción A — Docker Compose (recomendada)

Requiere Docker Desktop.

```bash
cp .env.example .env
docker compose up -d --build
```

Esto levanta:
- **PostgreSQL** en `localhost:5432`, con el esquema (`ddl.sql`), el trigger de validación (`triggers.sql`) y datos semilla (`seed.sql`) aplicados automáticamente en el primer arranque.
- **Backend** en `http://localhost:3000` (healthcheck en `/health`).
- **Frontend** en `http://localhost:5173`.

Para reiniciar desde cero (reaplica los scripts SQL):

```bash
docker compose down -v
docker compose up -d --build
```

### Opción B — Local sin Docker

Requiere Node.js 20+ y PostgreSQL 15+ corriendo localmente.

```bash
# 1) Base de datos
psql -U postgres -c "CREATE DATABASE sersaprosa;"
psql -U postgres -d sersaprosa -f database/ddl.sql
psql -U postgres -d sersaprosa -f database/triggers.sql
psql -U postgres -d sersaprosa -f database/seed.sql

# 2) Backend
cd backend
cp .env.example .env   # ajustar credenciales de DB si aplica
npm install
npm run start:dev      # http://localhost:3000

# 3) Frontend (en otra terminal)
cd frontend
cp .env.example .env
npm install
npm run dev             # http://localhost:5173
```

## Credenciales de prueba

Usuario semilla (creado por `database/seed.sql`):

| Email                     | Password           | Rol   |
|---------------------------|---------------------|-------|
| `admin@sersaprosa.test`   | `Sersaprosa123!`    | ADMIN |

Generar un JWT de prueba:

```bash
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@sersaprosa.test","password":"Sersaprosa123!"}'
```

Usarlo en el resto de endpoints:

```bash
curl http://localhost:3000/api/v1/packages/TRK-DEMO-0001 \
  -H "Authorization: Bearer <accessToken>"
```

Datos semilla adicionales para probar `PATCH .../status`:
- Sucursal Centro: `8bcbb5b5-cd1e-4237-87ea-bf7a7d4ea286`
- Sucursal Norte: `b91f4286-8282-4bc0-8a9a-56c11e9ec415`
- Vehículo activo (Centro): `a518cb8b-ab5c-4d4f-a315-1d8aebe7b747`
- Repartidor: `fdba50a5-e174-48ec-b6fe-bf5870f53663`
- Paquete de ejemplo: `TRK-DEMO-0001`

## Decisiones de diseño

- **NestJS + Vue 3**: stack permitido por el reto y con el que hay más experiencia previa; NestJS aporta arquitectura modular (controller → service → repository) out-of-the-box.
- **Capas explícitas en el backend**: cada dominio (`packages`, `auth`, `users`) separa controller, service y repository, para que la validación de negocio (ver más abajo) no viva pegada al controlador.
- **Regla de negocio duplicada a propósito (servicio + trigger)**: la restricción "no EN_TRANSITO sin repartidor y vehículo activo" vive tanto en `PackagesService.updateStatus` (para dar un error HTTP claro y rápido) como en el trigger `trg_validar_transicion_en_transito` de Postgres (para que la integridad se mantenga incluso si alguien escribe directamente en la base, fuera de la API).
- **Historial vía trigger, no vía código de aplicación**: `trg_registrar_historial_estado` inserta en `estados_envio` automáticamente en cada `INSERT`/`UPDATE OF estado` sobre `paquetes`, así el historial nunca puede desincronizarse del estado actual aunque se actualice la fila desde otro proceso.
- **`synchronize: false` en TypeORM**: el esquema autoritativo es el SQL en `/database`; las entidades solo mapean sobre él. Evita divergencia entre "lo que Nest cree que existe" y "lo que la base realmente tiene" (índices, triggers, constraints).
- **Índice compuesto `(sucursal_origen_id, estado, fecha_entrega)`**: soporta directamente el reporte de entregas por sucursal/mes sin Full Table Scan — razonamiento completo en `database/queries.sql`.

## Modelo de datos

Ver [`docs/er-diagram.md`](docs/er-diagram.md) para el diagrama entidad-relación completo (mermaid) y el detalle de cada tabla.

Entidades: `sucursales`, `vehiculos`, `repartidores`, `paquetes`, `estados_envio` (historial), `usuarios` (auth).

## Seguridad

- **Inyección SQL**: descartada por diseño — todo el acceso a datos pasa por TypeORM (queries parametrizadas), sin concatenación de strings en ningún punto.
- **Validación/sanitización de entrada**: `class-validator` con `whitelist: true` + `forbidNonWhitelisted: true` en el `ValidationPipe` global — cualquier campo no declarado en el DTO es rechazado, no solo ignorado.
- **Cabeceras HTTP**: `helmet()` en el backend (protege contra clickjacking, sniffing de MIME, etc.).
- **Rate limiting**: `@nestjs/throttler` global (100 req/min por defecto) contra fuerza bruta y abuso.
- **Autenticación**: JWT (`@nestjs/jwt` + `passport-jwt`), contraseñas con `bcrypt` (nunca en texto plano), todos los endpoints de `packages` protegidos con `JwtAuthGuard`.
- **XSS**: Vue escapa por defecto todo el contenido interpolado en el template (no se usa `v-html` en ningún componente); el backend nunca refleja HTML sin escapar en las respuestas de error.
- **Errores estandarizados**: filtro global (`HttpExceptionFilter`) que nunca filtra stack traces al cliente; los 500 se registran en el log del servidor pero el cliente solo recibe `{ statusCode, message, error, timestamp }`.

**Herramientas SAST/DAST recomendadas para un pipeline real:**
- **SAST**: [Semgrep](https://semgrep.dev/) o SonarQube sobre `/backend` y `/frontend` en cada PR.
- **DAST**: OWASP ZAP baseline scan apuntando al backend desplegado en un entorno de staging.
- **Dependencias**: `npm audit` / Dependabot para vulnerabilidades conocidas en dependencias.

**Cobertura OWASP Top 10 (resumen):**
| Riesgo | Mitigación |
|---|---|
| A01 Broken Access Control | `JwtAuthGuard` en todos los endpoints de negocio |
| A02 Cryptographic Failures | `bcrypt` para contraseñas, JWT firmado con secreto de entorno |
| A03 Injection | ORM con queries parametrizadas, sin SQL dinámico |
| A05 Security Misconfiguration | `helmet`, CORS explícito, `.env` fuera de git |
| A07 Identification and Authentication Failures | JWT con expiración, rate limiting en login |
