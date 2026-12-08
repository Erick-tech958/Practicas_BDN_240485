# Práctica 04 — Procesos de simulación de compra

Repositorio de la práctica de Bases de Datos. Incluye el respaldo MySQL de trabajo, semillas de productos y categorías, consultas de verificación y la aplicación publicada en GitHub Pages.

**GitHub Pages:** [Abrir Practica04](https://erick-tech958.github.io/Practicas_BDN_240485/Practica04/)

## Estructura

```text
Practica04/
├── backups/      # Respaldo fuente de la base MySQL
├── data/         # Metadatos del esquema usados por la aplicación
├── docs/         # Aplicación publicada en GitHub Pages
├── queries/      # Casos de prueba y consultas de verificación
├── scripts/      # Scripts SQL de configuración y migración
└── seeds/        # Datos de prueba de productos y categorías
```

## Base de datos

El respaldo inicial está en `backups/240485_28.10.26.sql` y corresponde a MySQL 8.0. Los cambios de esquema y los escenarios de compra se documentarán como scripts SQL para poder aplicarlos y verificarlos en la base `db_test`.

Los casos de prueba contemplan registro de usuarios, carrito, órdenes, métodos y transacciones de pago, envíos, cancelaciones, devoluciones y reembolsos. Los datos de tarjetas son simulados; la aplicación debe guardar la referencia/token del método y sus últimos cuatro dígitos, no el número completo.

## Aplicación local

Requiere Node.js.

```bash
npm install
npm run dev
```

## Actualizar GitHub Pages

La aplicación usa `docs/` como raíz de Vite. Para generar la versión de publicación:

```bash
npm run build
```

Luego se deben publicar los cambios de `docs/` en la rama `Practica04` del repositorio. El sitio se sirve desde la carpeta `Practica04/` del proyecto de GitHub Pages.
