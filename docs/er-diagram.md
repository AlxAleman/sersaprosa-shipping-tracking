# Diagrama Entidad-Relación

```mermaid
erDiagram
    SUCURSALES ||--o{ VEHICULOS : tiene
    SUCURSALES ||--o{ REPARTIDORES : tiene
    SUCURSALES ||--o{ PAQUETES : "origen/destino"
    VEHICULOS ||--o{ REPARTIDORES : asignado_a
    REPARTIDORES ||--o{ PAQUETES : entrega
    VEHICULOS ||--o{ PAQUETES : transporta
    PAQUETES ||--o{ ESTADOS_ENVIO : historial

    SUCURSALES {
        uuid id PK
        string nombre
        string direccion
        string ciudad
        bool activo
    }

    VEHICULOS {
        uuid id PK
        string placa
        string tipo
        bool activo
        uuid sucursal_id FK
    }

    REPARTIDORES {
        uuid id PK
        string nombre
        string telefono
        bool activo
        uuid sucursal_id FK
        uuid vehiculo_id FK
    }

    PAQUETES {
        uuid id PK
        string tracking_number
        string descripcion
        numeric peso_kg
        uuid sucursal_origen_id FK
        uuid sucursal_destino_id FK
        uuid repartidor_id FK
        uuid vehiculo_id FK
        enum estado
        timestamp fecha_creacion
        timestamp fecha_entrega
    }

    ESTADOS_ENVIO {
        uuid id PK
        uuid paquete_id FK
        enum estado
        string ubicacion
        string comentario
        timestamp created_at
    }

    USUARIOS {
        uuid id PK
        string email
        string password_hash
        string nombre
        enum rol
    }
```

## Decisiones de diseño

- **UUID como PK**: evita colisiones al combinar datos de múltiples sucursales/orígenes y no expone el volumen de registros (a diferencia de un serial incremental) en `tracking_number`.
- **`estados_envio` como historial append-only**: se llena automáticamente vía trigger (`trg_registrar_historial_estado`) cada vez que cambia `paquetes.estado`, así el historial nunca se desincroniza del estado actual.
- **`repartidor_id` / `vehiculo_id` nullable en `paquetes`**: un paquete puede existir en estado `REGISTRADO` o `EN_SUCURSAL` sin tener aún repartidor/vehículo asignado; el trigger de validación (`triggers.sql`) es el que impide avanzar a `EN_TRANSITO` sin ambos.
- **Índice compuesto `(sucursal_origen_id, estado, fecha_entrega)`**: soporta directamente el reporte de paquetes entregados por sucursal/mes sin Full Table Scan (razonamiento completo en `queries.sql`).
