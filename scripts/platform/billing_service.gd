class_name BillingService
extends RefCounted
## Compras tras interfaz. Implementación SIMULADA (no cobra nada).
##
## TODO(Fase 3 · Play Billing real):
## 1. Crear productos en Play Console (p. ej. "capitulos_extra", "cosmeticos_pack").
## 2. Integrar el plugin oficial GodotGooglePlayBilling y sustituir purchase().
## 3. Verificar recibos y restaurar compras al arrancar.
static func purchase(product_id: String, on_done: Callable) -> void:
	push_warning("BillingService simulado: compra no realizada (" + product_id + ")")
	on_done.call(false)
