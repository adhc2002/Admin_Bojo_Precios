# Mi Bojó Admin — refactor 2026

## Qué cambia
- Nuevo sistema visual global Material 3 con tokens centralizados en `lib/core/theme/bojo_admin_theme.dart`.
- Nuevo dashboard responsive con búsqueda, módulos agrupados y KPIs conectados a Firestore.
- Nuevos widgets reutilizables en `lib/core/widgets/`.
- Nuevos modelos y servicio de métricas.
- Auditorías más robustas: estados explícitos, soporte para `cancelado`, actualización de stock con merge y timestamp de auditoría.
- Los borradores del cuadre Z permanecen separados por sede.

## Colecciones de Firebase conservadas
- `productos`
- `auditoria_reportes`
- `historial_financiero`
- `dispositivos`
- las demás colecciones existentes del proyecto no fueron renombradas.

## Credencial de notificaciones
Por seguridad, el ZIP no incluye ninguna clave privada. Se dejó:
`assets/llave_firebase.example.json`

Antes de usar el módulo de Comunicaciones Push, coloca tu archivo real como:
`assets/llave_firebase.json`

No subas ese archivo a repositorios públicos.

## Validación local recomendada
En tu PC, desde la raíz:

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

## Nota
No pude ejecutar Flutter/Dart dentro del entorno de esta entrega, así que la validación final debe hacerse en el mismo PC donde tienes el SDK de Flutter y las credenciales de Firebase.
