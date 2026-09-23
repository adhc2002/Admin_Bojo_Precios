# Mapa de la nueva experiencia

## 1. Centro de Control

Entrada principal orientada a la app cliente:
- estado operativo
- KPIs de catálogo, auditoría, pedidos y dispositivos
- prioridad operativa
- atajos de publicación/configuración
- salud rápida de la plataforma
- catálogo de módulos agrupado por área

## 2. App cliente

- Catálogo central
- Configuración de la app
- Banners y campañas
- Comunicaciones
- Buzón y reseñas
- BoShop AI

## 3. Operación

- Auditoría de inventario
- Excel Hub
- Punto de venta

## 4. Delivery

- Pedidos
- Operadores
- Zonas

## 5. Administración

- Gestión de asociados
- Aportes y códigos
- Dispositivos

## 6. Sistema

- Mantenimiento de Firestore

Las pantallas antiguas que no se usan como entrada directa pueden mantenerse físicamente en `lib/` para no romper dependencias. La navegación principal deja de depender de ellas como módulos independientes cuando no aportan valor al centro de control.
