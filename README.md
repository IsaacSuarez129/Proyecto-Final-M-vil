# PVM - Punto de Venta Móvil

Sistema de Punto de Venta (POS) para tablets, desarrollado como proyecto
universitario con Flutter y Supabase.

> **Estado:** funcional. Incluye login con Google, perfiles de cajero con PIN y foto,
> apertura y cierre de turno con corte de caja, catálogo de productos, gestor
> multi-ticket (hasta 5 ventas simultáneas), cobro con cálculo de cambio, registro
> de ventas en Supabase, ticket digital en PDF, exportación del corte a PDF y CSV
> y un dashboard de ingresos para el administrador.

## Funcionalidades

Implementado:
- [x] Estructura del proyecto por features
- [x] Pantalla principal: lista de productos, cuadrícula de botones, panel de
      Total / Pago / Cambio con teclado numérico y botón de cobrar
- [x] Diseño adaptable a distintos tamaños de pantalla (SafeArea y layout
      compacto/amplio)
- [x] Login de administrador (Google)
- [x] Cambio rápido de turno para cajeros (perfil + PIN de 4 dígitos)
- [x] Apertura de turno con registro de saldo inicial en caja
- [x] Catálogo de productos desde Supabase
- [x] Gestor multi-ticket (hasta 5 tickets abiertos guardados localmente con SharedPreferences)
- [x] Cobro, registro de venta en Supabase y ticket digital en PDF
- [x] Corte de caja: registro de gastos rápidos y cierre de turno con cálculo de efectivo esperado y diferencia
- [x] Exportación del corte a PDF y CSV
- [x] Dashboard de estadísticas de ingresos

Mejoras futuras:
- [ ] Historial de cortes anteriores
- [ ] Redefinir el alcance de los gastos rápidos
- [ ] Agregar al ticket un producto escaneado (código + Enter)
- [ ] Extraer la lógica de cobro a un controlador con Riverpod

## Tecnologías

- Flutter / Dart
- Supabase (Auth con Google, Database con RLS y Storage para fotos de perfil)
- SharedPreferences (tickets abiertos guardados localmente)
- pdf y csv (ticket de venta y corte de caja)
- share_plus y path_provider (guardar y compartir archivos)
- fl_chart (gráficas del dashboard)
- crypto (hash del PIN con sal)
- Riverpod y go_router: declarados para una etapa posterior

## Autor

Isaac Suárez 2026