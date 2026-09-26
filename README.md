# Mi Bojó · Centro de Control

Panel administrativo de **Flutter** para controlar la app cliente de Productores Bojó.

## Objetivo

Unificar la experiencia administrativa sin perder las colecciones ni los flujos de negocio existentes. Prioriza lo que impacta al cliente: catálogo, contenido, campañas, comunicaciones, pedidos, delivery, auditorías y salud de la plataforma.

## Estructura

- `lib/core/bojo_admin_theme.dart`: sistema visual Material 3.
- `lib/core/widgets/`: superficies, KPIs y headers compartidos.
- `lib/core/services/admin_metrics_service.dart`: métricas agregadas del centro de control.
- `lib/screens/dashboard_screen.dart`: Centro de Control responsive.
- `lib/screens/configuraciones_screen.dart`: configuración de app reorganizada por propósito.
- `lib/screens/banner_config_screen.dart`: configuración OTA (actualizaciones de la app cliente).
- `lib/screens/revision_auditorias/`: modelos, servicios y widgets de auditorías.
- `lib/screens/apartado_delivery/`: administración de pedidos, escáner y zonas de delivery.

## Funcionalidades

### 🚀 Centro de Mando OTA
Publica actualizaciones a la app cliente sin pasar por tiendas:
- `activo` / `es_actualizacion` / `version_requerida` / `apk_url` / `obligatorio` / `titulo`
- Documento: `configuracion_app/banner_emergente` en Firestore
- La app cliente escucha en vivo y muestra modal + botón de descarga

### 📦 Inventario y auditorías
- Inventario, edición de productos, hub de Excel
- Auditorías temporales/consolidadas, monitor de inventario, reportes Z, ubicaciones
- Servicios: Firestore, Excel, financiero local

### 💰 Operaciones
- Cuadre de caja, pedidos, delivery con zonas, comunicaciones (avisos/push)
- Gestión de asociados, clientes, dispositivos, comentarios

## Colecciones conservadas

`productos`, `configuracion_app`, `configuracion/sistema`, `auditoria_reportes`, `historial_financiero`, `pedidos`, `operadores`, `delivery_zonas`, `asociados`, `reportes_codigos`, `dispositivos`, `comentarios_clientes`, `historial_avisos`, `configuracion`, `cajas_abiertas`.

## Credenciales

La credencial privada (`assets/llave_firebase.json`) está excluida del repositorio (.gitignore). Restáurala de forma privada en tu copia local.

BoShop no lleva claves incrustadas. Arranca con:

```bash
flutter run --dart-define=BOSHOP_GEMINI_API_KEY=TU_CLAVE
```

Claves de API externas (OpenRouter, Pixabay) vía `--dart-define`, nunca en el código.

No subas claves privadas al repositorio.

## Validación en tu PC

```bash
flutter clean
flutter pub get
flutter analyze
flutter run
```

Build de release:

```bash
flutter build apk --release
```

## 📋 Historial de mejoras

| Fecha | Mejora |
|---|---|
| 2026-09 | Configuración OTA publicable a la app cliente (banner + APK + versión) |
| 2026-09 | Módulo de auditorías (modelos, servicios, widgets, reportes Z) |
| 2026-09 | Delivery: pedidos, escáner y zonas |
| 2026-09 | Core visual Material 3 (tema, KPIs, superficies compartidas) |
| 2026-04 | Primer commit: panel admin premium responsivo, limpieza de comentarios |
