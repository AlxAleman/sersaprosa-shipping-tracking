# Informe de entrega — Módulo de Gestión de Envíos y Rastreo

**Repositorio:** https://github.com/AlxAleman/sersaprosa-shipping-tracking

Este documento explica, punto por punto, qué se construyó para cada requisito del reto, cómo funciona y cómo se comprobó que realmente funciona (no solo que el código "se ve bien"). La idea es que cualquier persona —tenga o no background técnico profundo— pueda leerlo y entender qué se entregó.

---

## El escenario

Se pidió un módulo para que la división de logística pueda: registrar paquetes, asignarles repartidor y vehículo, mover su estado de envío de forma controlada, y consultar de forma segura el historial completo de cada paquete. El sistema se dividió en cuatro partes que se explican abajo: la base de datos, el backend (la API), el frontend (la interfaz web) y las prácticas de seguridad/DevOps.

---

## Módulo 1 — Base de datos y optimización (SQL)

### 1. Reporte de entregas optimizado

Se pidió una consulta que responda "¿cuántos paquetes se entregaron por sucursal el último mes, y cuánto tardaron en promedio?", y que esa consulta funcione rápido incluso si la tabla tiene más de un millón de filas.

Archivo: [`database/queries.sql`](../database/queries.sql)

```sql
SELECT
  s.id, s.nombre,
  COUNT(p.id) AS total_entregados,
  ROUND(AVG(EXTRACT(EPOCH FROM (p.fecha_entrega - p.fecha_creacion)) / 3600.0)::numeric, 2)
    AS promedio_horas_entrega
FROM sucursales s
JOIN paquetes p ON p.sucursal_origen_id = s.id
WHERE p.estado = 'ENTREGADO'
  AND p.fecha_entrega >= date_trunc('month', now()) - INTERVAL '1 month'
  AND p.fecha_entrega <  date_trunc('month', now())
GROUP BY s.id, s.nombre
ORDER BY total_entregados DESC;
```

Para que sea rápida, se creó un índice especial pensado exactamente para esta consulta — archivo [`database/ddl.sql`](../database/ddl.sql):

```sql
CREATE INDEX idx_paquetes_sucursal_estado_fecha
  ON paquetes (sucursal_origen_id, estado, fecha_entrega);
```

Agrupa por sucursal, filtra por estado "entregado" y por rango de fechas, en ese orden — que es el orden en que la base de datos puede aprovecharlo mejor (el razonamiento completo, columna por columna, está comentado dentro de `queries.sql`).

**Cómo se comprobó:** no nos quedamos con la teoría. Se generó una tabla de prueba con 1.2 millones de paquetes simulados (con datos distribuidos de forma realista a lo largo de 2 años, no todos amontonados — script en [`database/benchmark-seed.sql`](../database/benchmark-seed.sql), que es una herramienta de desarrollo, no parte del entregable) y se le pidió a PostgreSQL que explicara cómo iba a ejecutar la consulta:

```
CON el índice:
  Index Scan using idx_paquetes_sucursal_estado_fecha on paquetes p
  Buffers: shared hit=3 read=3        →  3 páginas leídas, 0.15 ms

SIN el índice (deshabilitado a propósito para comparar):
  Parallel Seq Scan on paquetes p
  Buffers: shared hit=714 read=43342  →  43,342 páginas leídas, ~121 ms
```

Eso es una diferencia de casi 14,000 veces menos trabajo. La prueba se corrió dentro de una transacción que se revirtió al final, así que no quedó ningún dato de prueba mezclado con los datos reales.

### 2. Regla de negocio: no se puede pasar a "En Tránsito" sin repartidor y vehículo

Se pidió que la base de datos misma impida que un paquete cambie a estado "En Tránsito" si no tiene un repartidor asignado y un vehículo activo. Esto se implementó como un **trigger** (una regla que la base de datos ejecuta automáticamente antes de guardar el cambio) — archivo [`database/triggers.sql`](../database/triggers.sql).

La regla cubre tres casos: sin repartidor asignado, sin vehículo asignado, y con un vehículo asignado pero que está marcado como inactivo. Cualquiera de los tres bloquea el cambio con un mensaje de error claro:

```sql
IF NEW.estado = 'EN_TRANSITO' THEN
  IF NEW.repartidor_id IS NULL THEN
    RAISE EXCEPTION 'No se puede marcar el paquete % como EN_TRANSITO sin un repartidor asignado', ...
  END IF;
  IF NEW.vehiculo_id IS NULL THEN
    RAISE EXCEPTION '... sin un vehículo asignado', ...
  END IF;

  SELECT activo INTO vehiculo_activo FROM vehiculos WHERE id = NEW.vehiculo_id;
  IF vehiculo_activo IS DISTINCT FROM TRUE THEN
    RAISE EXCEPTION '... el vehículo asignado no está activo', ...
  END IF;
END IF;
```

Se aplica tanto al crear un paquete directamente en ese estado como al actualizarlo:

```sql
CREATE TRIGGER trg_validar_transicion_en_transito
  BEFORE UPDATE OF estado ON paquetes
  FOR EACH ROW WHEN (NEW.estado = 'EN_TRANSITO')
  EXECUTE FUNCTION fn_validar_transicion_en_transito();
```

**Cómo se comprobó:** se corrió un script de prueba (`database/triggers_test.sql`) directamente contra la base de datos real, dentro de una transacción de prueba, cubriendo los tres casos inválidos y un caso válido. Los tres casos inválidos fueron rechazados correctamente, y el caso válido (repartidor + vehículo activo) sí se aceptó, quedando además registrado en el historial del paquete.

Como beneficio extra: mientras probábamos otra cosa (la carga masiva de datos de prueba), este mismo trigger rechazó por sí solo un intento de guardar datos inconsistentes — es decir, ya demostró que funciona en un escenario real, no solo en el test diseñado para probarlo.

---

## Módulo 2 — Backend y API REST

Se construyó con **NestJS + TypeScript**, conectado a PostgreSQL.

### Los tres endpoints pedidos

Rutas: [`backend/src/packages/packages.controller.ts`](../backend/src/packages/packages.controller.ts) · Lógica: [`packages.service.ts`](../backend/src/packages/packages.service.ts)

1. **`POST /api/v1/packages`** — registra un paquete nuevo. Antes de guardar nada, valida estrictamente los datos que llegan ([`create-package.dto.ts`](../backend/src/packages/dto/create-package.dto.ts)):

   ```typescript
   export class CreatePackageDto {
     @IsString() @MinLength(3) @MaxLength(255)
     descripcion: string;

     @IsNumber() @IsPositive()
     pesoKg: number;

     @IsUUID()
     sucursalOrigenId: string;

     @IsUUID()
     sucursalDestinoId: string;
   }
   ```
   Rechaza pesos negativos, textos vacíos o demasiado cortos, IDs que no tienen formato de identificador válido, y cualquier campo extra que no se espera (para que nadie pueda "colar" datos no previstos).

2. **`GET /api/v1/packages/{tracking_number}`** — devuelve el detalle completo del paquete junto con su historial de estados ordenado cronológicamente.
3. **`PATCH /api/v1/packages/{tracking_number}/status`** — actualiza el estado del paquete, respetando la misma regla de negocio del trigger (no se puede pasar a "En Tránsito" sin repartidor y vehículo activo), pero devolviendo un error HTTP claro en vez de un error críptico de base de datos.

**Cómo se comprobó:** los tres endpoints se probaron en vivo contra el sistema corriendo (no solo leyendo el código): se hizo login, se creó un paquete, se consultó con su historial, y se le cambió el estado paso a paso, confirmando en cada caso que la respuesta era la esperada.

### Requisitos adicionales del backend

- **Autenticación con JWT:** para poder usar cualquiera de los tres endpoints hace falta iniciar sesión primero (`POST /api/v1/auth/login`) y usar el token que devuelve. Sin ese token, o con un token inválido, el sistema responde "no autorizado" antes siquiera de tocar la lógica de negocio. Archivo: [`auth/guards/jwt-auth.guard.ts`](../backend/src/auth/guards/jwt-auth.guard.ts), aplicado en el controller con `@UseGuards(JwtAuthGuard)`.
- **Arquitectura en capas (Controller → Service → Repository):** cada endpoint pasa por tres capas separadas: [`packages.controller.ts`](../backend/src/packages/packages.controller.ts) (recibe la petición HTTP) → [`packages.service.ts`](../backend/src/packages/packages.service.ts) (reglas de negocio) → [`packages.repository.ts`](../backend/src/packages/packages.repository.ts) (habla con la base de datos). Esto hace que la lógica de negocio no dependa de cómo llega la petición, y facilita cambiar una capa sin tocar las otras.
- **Errores estandarizados:** todos los errores de la API —sin importar de dónde vengan— responden siempre con el mismo formato, definido en [`common/filters/http-exception.filter.ts`](../backend/src/common/filters/http-exception.filter.ts):

  ```typescript
  interface ErrorResponseBody {
    statusCode: number;
    message: string | string[];
    error: string;
    timestamp: string;
  }
  ```
  Se comprobaron en vivo los cuatro casos pedidos:
  - **400** (datos inválidos): probado enviando un paquete con peso negativo y campos inventados.
  - **401** (sin autorización): probado sin token y con un token inválido.
  - **404** (no encontrado): probado consultando un tracking number que no existe.
  - **500** (error inesperado del servidor): se encontró y probó un caso real donde esto podía pasar (asignar un vehículo que no existe en un cambio de estado que no fuera "En Tránsito"), y se confirmó que el cliente nunca ve detalles internos del error — pero el servidor sí guarda el detalle completo en su log, para poder investigarlo después. Una vez identificado este caso, se corrigió: ahora ese mismo intento responde con un **404** claro en vez de un 500 genérico, que es más útil para quien usa la API.

---

## Módulo 3 — Frontend (interfaz web)

Se construyó con **Vue 3 + Vite + TypeScript**, con una interfaz pensada para verse bien tanto en computadora como en celular.

### Vista de rastreo

Hay un formulario donde se ingresa el número de tracking ([`views/PackagesView.vue`](../frontend/src/views/PackagesView.vue)), y el resultado se muestra con una barra de progreso horizontal ([`components/ShipmentStepper.vue`](../frontend/src/components/ShipmentStepper.vue), parecida a las que usan las paqueterías reales) que indica en qué etapa está el envío — registrado, en sucursal, en tránsito o entregado — más un historial detallado debajo con fecha y hora de cada cambio ([`components/TrackingHistory.vue`](../frontend/src/components/TrackingHistory.vue)). Los envíos cancelados se muestran de forma diferenciada.

Además, se agregó una tabla con todos los paquetes registrados, donde se puede hacer clic en cualquier fila para ver ese mismo detalle sin salir de la página.

### Manejo de estados de carga

Cada vez que la interfaz pide datos al servidor, pasa por tres momentos claros — implementado en un composable reutilizable, [`composables/useAsyncState.ts`](../frontend/src/composables/useAsyncState.ts):

```typescript
export type AsyncStatus = 'idle' | 'loading' | 'success' | 'error';

export function useAsyncState<T, Args extends unknown[]>(fn: (...args: Args) => Promise<T>) {
  const status: Ref<AsyncStatus> = ref('idle');
  const data: Ref<T | null> = ref(null);
  const errorMessage: Ref<string | null> = ref(null);
  // execute() corre fn(), setea 'loading', y termina en 'success' o 'error'
  return { status, data, errorMessage, execute };
}
```

Se le muestra al usuario el mensaje correspondiente en cada caso ("cargando", "listo" o "hubo un error"), en vez de dejarlo mirando una pantalla en blanco o congelada.

Sobre la eficiencia: solo se guarda como "estado global" lo que de verdad necesita compartirse entre toda la aplicación — la sesión del usuario, en [`stores/auth.ts`](../frontend/src/stores/auth.ts). Todo lo demás vive dentro de cada componente, y los cálculos que se repiten (como ordenar el historial por fecha) se memorizan con `computed()` para no recalcularse en cada actualización de pantalla innecesariamente.

**Cómo se comprobó:** se probó la interfaz en un navegador real (con capturas de pantalla), iniciando sesión, buscando paquetes, expandiendo filas de la tabla, y verificando los cinco estados posibles con sus colores e íconos correspondientes.

---

## Módulo 4 — Ciberseguridad y DevOps (bonus)

### Seguridad

- **Inyección SQL:** no es posible porque toda la comunicación con la base de datos pasa por un ORM (TypeORM) que arma las consultas de forma segura — no hay ningún punto del código donde se construya una consulta SQL pegando texto directamente. Se verificó buscando ese patrón en todo `backend/src`:
  ```
  grep -rE "query\(|createQueryBuilder|\.raw\(" backend/src   →  sin resultados
  ```
- **XSS (inyección de scripts en el navegador):** Vue, el framework del frontend, escapa automáticamente cualquier texto que se muestre en pantalla, así que aunque un dato malicioso llegara desde el servidor, no se ejecutaría como código. Se verificó que en ningún componente se usa la función que se salta esa protección:
  ```
  grep -r "v-html" frontend/src   →  sin resultados
  ```
- **Recomendaciones documentadas:** en el [`README.md`](../README.md) del proyecto (sección "Seguridad") se explica qué herramientas se usarían en un entorno real para auditar el código de forma continua (análisis estático tipo Semgrep/SonarQube, análisis dinámico tipo OWASP ZAP), y una tabla que resume cómo se cubre cada uno de los riesgos más comunes del top 10 de OWASP.

### Contenedores (Docker)

Tanto el backend ([`backend/Dockerfile`](../backend/Dockerfile)) como el frontend ([`frontend/Dockerfile`](../frontend/Dockerfile)) tienen su propio Dockerfile de "dos etapas" (una para construir la aplicación, otra más liviana solo para ejecutarla, lo cual da imágenes más chicas y rápidas de desplegar). Además, hay un único archivo [`docker-compose.yml`](../docker-compose.yml) que levanta todo el sistema completo —base de datos, backend y frontend— con un solo comando: `docker compose up`.

**Cómo se comprobó:** se levantó el sistema completo así varias veces durante el desarrollo, incluyendo pruebas desde cero (borrando todos los datos y dejando que se vuelvan a crear automáticamente), confirmando que los tres servicios arrancan sanos y se pueden usar de inmediato.

---

## Entrega

El código está organizado tal como se pidió, en carpetas separadas por responsabilidad:

```
/backend    → API (NestJS)
/frontend   → interfaz web (Vue)
/database   → ddl.sql, triggers.sql, queries.sql, seed.sql, triggers_test.sql
              (benchmark-seed.sql es una herramienta de desarrollo, no parte del entregable)
/docs       → diagramas y este informe
```

El archivo `README.md` en la raíz del repositorio incluye:
- Instrucciones para levantar el proyecto en un solo paso con `docker compose up` (y también una opción manual sin Docker, por si se prefiere).
- Credenciales de prueba listas para usar (`admin@sersaprosa.test` / `Sersaprosa123!`) y el comando exacto para generar un token JWT de ejemplo.
- Una explicación de las decisiones de arquitectura más importantes y por qué se tomaron.

**Repositorio:** https://github.com/AlxAleman/sersaprosa-shipping-tracking
