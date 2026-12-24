---
name: impulsoerp
description: Consulta datos operativos de ImpulsoERP en solo lectura (pedidos, albaranes, stock, clientes, facturas, etc.) usando el catálogo real y paginación.
---

# ImpulsoERP

Usa `mdi_erp` para consultas operativas. Es un canal de solo lectura.

## Flujo recomendado

1. Si no conoces el módulo, recurso o filtros disponibles, llama primero a `erp_catalogo`.
2. Llama a `erp_consultar` con `modulo`, `recurso`, los filtros (`donde`, `parametros`), los `campos` necesarios y un `limit` razonable. No pidas columnas de más.
3. Si la respuesta trae `pagination.next_after`, continúa hasta completar lo que pidió el usuario. Para contar usa `resumen: {"op": "contar"}` en lugar de traer todas las filas.
4. Para pedidos de salida sin transportista y sin departamento, usa `erp_pedidos_sin_asignar` (opciones `excluir_cancelados`, `solo_total`, `desde`, `hasta`, `after`).

## Presentación

- Resume en tablas o listas claras, con los identificadores humanos: documento, número de pedido/albarán, cliente, transportista y fecha.
- Indica que los datos son una consulta de ImpulsoERP y, si la lista es parcial, dilo expresamente.
- No afirmes que has creado, editado o borrado nada: este servidor no escribe.
