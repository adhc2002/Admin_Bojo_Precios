# Revisión de auditorías — consolidación segura de inventarios

## Qué cambió

1. El socio puede seguir escribiendo libremente el nombre del pasillo.
2. Administración define las **ubicaciones consolidadas** y sus alias.
3. Un nombre no reconocido NO se asigna automáticamente: queda como incidencia.
4. La conciliación física usa únicamente reportes **aprobados** del día/ciclo seleccionado.
5. Si falta una ubicación esperada, el monitor muestra **En espera** y no calcula faltantes reales.
6. Si hay dos reportes aprobados para la misma ubicación, el sistema bloquea el cierre y lo marca como **duplicado**.
7. Aprobar un reporte ya no modifica `stock_sede`.
8. El stock se actualiza únicamente cuando administración pulsa **Cerrar inventario** y todas las ubicaciones esperadas están completas y sin incidencias.
9. Los productos que no aparecen explícitamente en los reportes no se fuerzan a cero durante el cierre.
10. Se agregó un servicio de reservas temporales para impedir que dos socios auditen simultáneamente el mismo producto dentro de un mismo inventario.

## Estructura Firestore nueva

### `configuracion_inventario/{sede}/ubicaciones/{ubicacionId}`

```text
sede: "sanare"
nombre: "Depósito"
alias: ["Depósito", "Deposito", "Bodega", "Depósito principal"]
activa: true
```

### `auditoria_temporal/{inventarioId}__{productoId}`

```text
inventario_id
producto_id
usuario_id
usuario_nombre
reservado_en
expira_en
estado: reservado | liberado
```

### `cierres_inventario/{cierreId}`

Guarda la evidencia del cierre: sede, fecha, ubicaciones consolidadas, reportes incluidos y cantidad de productos actualizados.

## Flujo nuevo

```text
SOCIO
  ↓
Escribe pasillo como siempre
  ↓
REPORTE
  ↓
Administración revisa
  ↓
APROBADO (sin tocar stock)
  ↓
Consolidación por ubicación administrativa
  ↓
¿faltan ubicaciones / aliases / hay duplicados?
  ├─ Sí → EN ESPERA
  └─ No → LISTO PARA CIERRE
               ↓
         CERRAR INVENTARIO
               ↓
       actualizar stock global
```

## Auditoría temporal

`AuditoriaTemporalService` queda preparado para que la pantalla del socio reserve un producto durante un tiempo limitado. La reserva tiene expiración automática y se libera al finalizar o cuando vence.

La integración visual completa en la pantalla del socio requiere el archivo donde actualmente se selecciona/bloquea el producto, porque ese archivo no está incluido en el paquete entregado en esta conversación.


## Ajustes de esta revisión

- El Excel maestro se persiste por sede en Firestore en `configuracion_inventario/{sede}/maestro/activo`, por lo que al salir de la pantalla o cerrar la app puede restaurarse sin volver a seleccionar el archivo.
- Mientras faltan ubicaciones, el monitor suma los reportes aprobados que ya llegaron y muestra `PROV` con la diferencia provisional. Esa cifra no se usa para cerrar ni actualizar el stock.
- Cuando todas las ubicaciones están completas, las diferencias dejan de ser provisionales y aparece `Rechequear inventarios`, que envía una solicitud de rechequeo grupal a todos los reportes que componen el inventario consolidado.
- Se corrigió la llamada de cierre para usar el consolidado físico real (`data.physical`).
