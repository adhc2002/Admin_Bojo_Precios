# Mi Bojó · Centro de Control

Versión reestructurada del panel administrativo para controlar la aplicación cliente de Productores Bojó.

## Objetivo

Unificar la experiencia administrativa sin perder las colecciones ni los flujos de negocio existentes. El panel ahora prioriza lo que impacta al cliente: catálogo, contenido, campañas, comunicaciones, pedidos, delivery, auditorías y salud de la plataforma.

## Nuevas bases

- `lib/core/bojo_admin_theme.dart`: sistema visual Material 3.
- `lib/core/widgets/`: superficies, KPIs y headers compartidos.
- `lib/core/services/admin_metrics_service.dart`: métricas agregadas del centro de control.
- `lib/screens/dashboard_screen.dart`: nuevo Centro de Control responsive.
- `lib/screens/configuraciones_screen.dart`: configuración de app reorganizada por propósito.
- Se mantiene la lógica de las pantallas operativas existentes, incluyendo Inventario, Excel Hub, Auditorías, Pedidos, Delivery, Comunicaciones, Reportes, Dispositivos y Mantenimiento.

## Colecciones conservadas

`productos`, `configuracion_app`, `auditoria_reportes`, `historial_financiero`, `pedidos`, `operadores`, `delivery_zonas`, `asociados`, `reportes_codigos`, `dispositivos`, `comentarios_clientes`, `historial_avisos` y `configuracion`.

## Credenciales

La credencial privada que antes estaba en `assets/llave_firebase.json` fue retirada del ZIP. Para habilitar el envío push actual, restaura ese archivo de forma privada en tu copia local.

BoShop ya no lleva una clave Gemini incrustada en el código. Arranca con:

`flutter run --dart-define=BOSHOP_GEMINI_API_KEY=TU_CLAVE`

No subas claves privadas al repositorio.

## Validación en tu PC

```bash
flutter clean
flutter pub get
flutter analyze
flutter run
```

Después:

```bash
flutter build apk --release
```

No se ejecutó `flutter analyze` ni `flutter build` en este entorno porque Flutter/Dart no están instalados aquí.
