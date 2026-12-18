class_name AdsService
extends RefCounted
## Anuncios tras interfaz. Implementación SIMULADA para el vertical slice.
##
## TODO(Fase 3 · AdMob real):
## 1. Crear cuenta AdMob y bloque recompensado; usar IDs de PRUEBA oficiales
##    de Google durante el desarrollo (recomp. Android: ca-app-pub-3940256099942544/5224354917).
## 2. Instalar plugin AdMob para Godot 4 (p. ej. godot-admob de poingstudios)
##    y sustituir show_rewarded() por la llamada real con consentimiento UMP (GDPR).
## 3. Pegar el ID real SOLO en la configuración de release, nunca en el repo público
##    si se decide mantenerlo privado. Actualizar Data Safety en Play Console.
## Sin anuncios forzados: solo recompensado voluntario (pista).

static func show_rewarded(on_reward: Callable) -> void:
	# Simulación: en el slice concede la recompensa tras una breve espera del llamante.
	on_reward.call()
