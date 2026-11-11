# Mi Bojó · Centro de Control

Panel administrativo de **Flutter** para controlar la app cliente de Productores Bojó.

> **Repositorios hermanos:** depende de [`bojo_mapa`](https://github.com/adhc2002/bojo_mapa) por ruta (`../bojo_mapa`). Clónalos juntos en la misma carpeta:
> ```bash
> git clone git@github.com:adhc2002/Admin_Bojo_Precios.git
> git clone git@github.com:adhc2002/bojo_mapa.git
> ```
> La app cliente vive en [`Bojo_Precios_App`](https://github.com/adhc2002/Bojo_Precios_App).

## Objetivo

Unificar la experiencia administrativa sin perder las colecciones ni los flujos de negocio existentes. Prioriza lo que impacta al cliente: catálogo, contenido, campañas, comunicaciones, pedidos, delivery, auditorías y salud de la plataforma.

## Estructura

- `lib/core/bojo_admin_theme.dart`: sistema visual Material 3.
- `lib/core/widgets/`: superficies, KPIs y headers compartidos (incluye `admin_module_frame.dart`).
- `lib/core/services/admin_metrics_service.dart`: métricas agregadas del centro de control.
- `lib/main.dart`: `AdminAuthGate` — exige sesión de Firebase y `asociados/{uid}` con `rol: admin` y `activo: true`.
- `lib/screens/admin_login_screen.dart`: acceso del administrador.
- `lib/screens/dashboard_screen.dart`: Centro de Control responsive.
- `lib/screens/configuraciones_screen.dart`: configuración de app reorganizada por propósito.
- `lib/screens/banner_config_screen.dart`: configuración OTA (actualizaciones de la app cliente).
- `lib/screens/banners_publicitarios_screen.dart`: banners publicitarios de la app cliente.
- `lib/screens/revision_auditorias/`: modelos, servicios y widgets de auditorías.
- `lib/screens/apartado_delivery/`: pedidos, zonas, y Estudio del mapa (`admin_mapa_screen.dart`).
- `lib/screens/inventory_widgets/presentaciones_catalogo_editor.dart`: presentaciones alternas por producto.
- `lib/services/callable_service.dart`: llamadas a Cloud Functions con respaldo HTTPS en Windows.

## Funcionalidades

### 🔐 Acceso del administrador
`AdminAuthGate` en `main.dart` escucha `authStateChanges()` y solo entra al panel si el usuario tiene un documento `asociados/{uid}` con `rol: admin` y `activo: true`. Sin sesión muestra `AdminLoginScreen`.

### 🗺️ Estudio del mapa
Editor del mapa comunitario (`bojo_mapa`) con subida de figuras PNG por Cloudinary. En **Windows** se abre además el editor publicado en Hosting mediante WebView2 (`webview_windows`), porque `google_maps_flutter` no tiene implementación en escritorio.

### 🔌 Cloud Functions desde Windows
`cloud_functions` **no tiene implementación nativa en Windows**: la llamada al canal falla con *"Unable to establish connection on channel"*. `llamarFuncion()` usa el plugin en Android/web y, en Windows, invoca la misma Callable por HTTPS con `Authorization: Bearer <idToken>`.

### 🚀 Centro de Mando OTA
Publica actualizaciones a la app cliente sin pasar por tiendas:
- `activo` / `es_actualizacion` / `version_requerida` / `apk_url` / `obligatorio` / `titulo`
- Documento: `configuracion_app/banner_emergente` en Firestore
- La app cliente escucha en vivo y muestra modal + botón de descarga

### 📦 Inventario y auditorías
- Inventario, edición de productos, hub de Excel
- **Presentaciones alternas** por producto (cajas, bultos, etc.)
- Auditorías temporales/consolidadas, monitor de inventario, reportes Z, ubicaciones
- Servicios: Firestore, Excel, financiero local

### 💰 Operaciones
- Cuadre de caja, pedidos, delivery con zonas, comunicaciones (avisos/push)
- Gestión de asociados (PIN con hash scrypt), clientes, dispositivos, comentarios

## Hosting

El panel se publica en un **sitio aparte** para no tocar la app de clientes:

```bash
firebase deploy --only hosting --project productores-bojo   # site: productores-bojo-admin
```

- Panel: https://productores-bojo-admin.web.app
- Editor del mapa: https://productores-bojo-admin.web.app/#mapa
- App de clientes (no tocar): https://productores-bojo.web.app

## Colecciones conservadas

`productos`, `configuracion_app`, `configuracion/sistema`, `auditoria_reportes`, `historial_financiero`, `pedidos`, `operadores`, `delivery_zonas`, `asociados`, `reportes_codigos`, `dispositivos`, `comentarios_clientes`, `historial_avisos`, `configuracion`, `cajas_abiertas`.

## Credenciales

La credencial privada (`assets/llave_firebase.json`) está excluida del repositorio (.gitignore). Restáurala de forma privada en tu copia local.

Las claves externas se pasan por `--dart-define`, nunca en el código:

```bash
flutter run --dart-define=GOOGLE_MAPS_API_KEY=TU_CLAVE `
            --dart-define=OPENROUTER_API_KEY=TU_CLAVE `
            --dart-define=PIXABAY_API_KEY=TU_CLAVE
```

- `GOOGLE_MAPS_API_KEY`: editor del mapa (Maps JavaScript + Geocoding).
- `OPENROUTER_API_KEY` / `PIXABAY_API_KEY`: se leen en `lib/constants/api_keys.dart`.

No subas claves privadas al repositorio.

## Validación en tu PC

```bash
flutter pub get
flutter analyze
flutter run
```

Builds:

```bash
flutter build windows --release   # panel de escritorio (.exe)
flutter build web --release       # panel para Hosting
```

El ejecutable de escritorio requiere **WebView2 Runtime** en la máquina (incluido en Windows 11 y en Windows 10 actualizado).

## 📦 Distribución

```bash
# Panel web en sitio aparte (no toca la app de clientes)
firebase deploy --only hosting --project productores-bojo
```

Los empaquetados de escritorio se guardan en `releases/` (ignorado en git; `*.zip` ya está en `.gitignore`).

## 📋 Historial de mejoras

| Fecha | Mejora |
|---|---|
| 2026-11 | Acceso del administrador: `AdminAuthGate` exige `asociados/{uid}` con `rol: admin` y `activo: true` |
| 2026-11 | Cloud Functions por HTTPS en Windows (`llamarFuncion`), porque `cloud_functions` no tiene implementación en escritorio |
| 2026-11 | Estudio del mapa con editor en WebView2 para Windows y sitio de Hosting propio |
| 2026-11 | Editor de presentaciones alternas por producto |
| 2026-11 | Banners publicitarios de la app cliente como módulo propio |
| 2026-11 | `admin_metrics_service` con un único timer/suscripción entre oyentes |
| 2026-10 | Marco de módulo con AppBar (regreso visible en Windows) |
| 2026-10 | Pedidos de delivery reorganizados por bloques de estado |
| 2026-09 | Configuración OTA publicable a la app cliente (banner + APK + versión) |
| 2026-09 | Módulo de auditorías (modelos, servicios, widgets, reportes Z) |
| 2026-09 | Delivery: pedidos, escáner y zonas |
| 2026-09 | Core visual Material 3 (tema, KPIs, superficies compartidas) |
| 2026-04 | Primer commit: panel admin premium responsivo, limpieza de comentarios |
