# Práctica 04 — Procesos de simulación de compra

Proyecto de Bases de Datos para modelar y documentar cinco procesos de compra: registro, carrito, orden, pagos, inventario, envío, cancelación, reembolso, reclamación y reenvío.

## GitPage

- **Aplicación, diccionario de datos y modelo EER:** [Abrir GitPage de Practica04](https://erick-tech958.github.io/Practicas_BDN_240485/Practica04/index.html)
- **Resumen visual de los cinco casos:** [Ver casos de prueba](https://erick-tech958.github.io/Practicas_BDN_240485/Practica04/casos-de-prueba.html)

El index de Practica04 muestra el esquema actualizado y tiene un acceso directo a los casos. El esquema publicado combina el respaldo base con la migración SQL de esta práctica.

## Cambios de base de datos

El respaldo fuente es [`backups/240485_28.10.26.sql`](backups/240485_28.10.26.sql), para MySQL 8.0. Se conserva como respaldo original; los cambios se aplican con [`scripts/practica04_compras_migration.sql`](scripts/practica04_compras_migration.sql).

La migración agrega un encabezado de orden (`tb_orders`), lo relaciona con las órdenes por vendedor, guarda el método de pago del usuario y sus mensualidades, y agrega soporte para puntos de recolección, cupones y reemplazos. También crea `sp_create_order_from_cart`, que convierte el carrito en una orden y agrupa sus artículos por proveedor. Las cantidades del carrito, las ofertas y los artículos de orden quedan relacionadas mediante claves foráneas. El respaldo contiene triggers que apuntan a siete tablas de auditoría ausentes; la migración también crea esas tablas para que los triggers operen durante los casos.

El index documenta **37 tablas, 322 columnas, 47 relaciones, 82 índices, 28 vistas, 72 triggers, 4 procedimientos y 4 funciones**. Los conteos de filas corresponden al respaldo original; las tablas nuevas de la migración comienzan vacías.

### Datos incluidos

El respaldo contiene **10,237 usuarios y 15,007 productos**. La tabla `tbd_products_users_providers` no tiene ofertas de proveedor cargadas. [`scripts/seed_products_provider.sql`](scripts/seed_products_provider.sql) relaciona los productos con el vendedor de prueba para poder ejecutar los escenarios. El archivo CSV `seeds/tb_products_5000.csv` contiene 5,000 filas de semilla adicionales.

Las tarjetas y cuentas de los escenarios son ficticias. Las consultas guardan una referencia simulada y los últimos cuatro dígitos en la tabla dependiente `tbd_user_payment_methods`; el número completo solo se usa como variable temporal de prueba.

## Casos de prueba

Cada consulta crea **un carrito**. Los casos 2–5 eligen un usuario activo que todavía no tenga carrito.

1. **Compra exitosa:** usuario nuevo; cinco productos distintos con cantidades 1–5; domicilio; débito simulado de 16 dígitos; un pago autorizado, inventario descontado y entrega a domicilio. [SQL del caso 1](queries/caso_prueba_1_compra_exitosa.sql).
2. **Reclamación y reenvío:** usuario registrado; diez productos aleatorios con cantidades 1–5; crédito simulado de 16 dígitos; seis mensualidades, cinco autorizadas y una rechazada por límite excedido; reclamación por daño y envío de reemplazo. La orden se marca atendida según el enunciado aunque la última mensualidad quede fallida. [SQL del caso 2](queries/caso_prueba_2_reclamacion_reenvio.sql).
3. **Cancelación y reembolso parcial:** tres productos de la misma categoría con cantidades 1–10; domicilio «Casa Papás»; método digital Spin y pago en efectivo; cancelación de un producto, ajuste de total, reembolso y entrega de los productos restantes. [SQL del caso 3](queries/caso_prueba_3_cancelacion_reembolso_parcial.sql).
4. **Recolección con un proveedor:** tres productos de un mismo proveedor con cantidades 1–3; cuenta SPEI simulada de 16 dígitos; la paquetería no encuentra quién reciba el pedido y el cliente lo recoge en un punto. El enunciado también menciona pago en efectivo; el script conserva SPEI como método de pago. [SQL del caso 4](queries/caso_prueba_4_recoleccion_proveedor.sql).
5. **Falta de inventario:** un producto con cantidad superior al stock; se registra el pago con cupón, se cancela la orden y se libera el cupón para reutilizarlo. [SQL del caso 5](queries/caso_prueba_5_fallo_inventario_cupon.sql).

El caso 2 registra la entrega en la dirección de trabajo que solicita, aunque el último paso del enunciado menciona recibir en casa. El caso 3 nombra Spin como método guardado y efectivo como medio del pago; ambos datos quedan registrados en sus tablas correspondientes.

## Cómo preparar y ejecutar los casos

En una instancia MySQL 8.0 de prueba:

1. Restaurar `backups/240485_28.10.26.sql` en la base `db_test`.
2. Ejecutar una vez [`scripts/practica04_compras_migration.sql`](scripts/practica04_compras_migration.sql).
3. Ejecutar [`scripts/remote_users_privileges_creation.sql`](scripts/remote_users_privileges_creation.sql) para crear roles y permisos. El script requiere la migración previa.
4. Ejecutar [`scripts/seed_products_provider.sql`](scripts/seed_products_provider.sql).
5. Conectarse con `app_web` o `app_movil` y ejecutar la consulta del caso deseado. Los escenarios usan `buyer` para registrar la compra y `order_processor` para simular las acciones del sistema.

### Validación de ejecución

Se restauró el respaldo en una instancia MySQL 8.0.46 temporal y aislada, se aplicaron la migración, los permisos y las ofertas de proveedor, y se ejecutaron los cinco casos con la cuenta `app_web`. Los cinco terminaron correctamente: compra y entrega, cinco mensualidades autorizadas y una rechazada con reclamación/reenvío, cancelación y reembolso parcial, recolección en punto, y cancelación por falta de inventario con liberación del cupón.

La instancia MySQL local permanente no pudo iniciarse desde este entorno porque Windows niega acceso al directorio de datos. Por ello, la migración quedó validada sobre una copia temporal del respaldo; todavía debe aplicarse a la instancia permanente para reflejar los cambios allí.

## Actualizar el index y la página de casos

Se requiere Node.js y Python. El build vuelve a generar `data/schema.json`, sincroniza el esquema en el index y compila la página de casos.

```bash
npm ci
npm run dev
```

Para compilar la publicación:

```bash
npm run build
```

El build genera ambas páginas en `dist/`. Para copiar la publicación a `docs/Practica04/` en la raíz del repositorio —la carpeta que sirve GitHub Pages— y dejarla disponible en el enlace de arriba, ejecutar:

```bash
npm run publish-pages
```

Este comando conserva la portada que ya existe en `docs/index.html` y publica Practica04 en su propia ruta, junto con la página `casos-de-prueba.html`.
