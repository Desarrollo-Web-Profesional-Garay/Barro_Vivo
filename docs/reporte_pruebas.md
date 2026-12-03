# Reporte de Pruebas de Software — Barro Vivo

**Aplicación:** Barro Vivo (`com.barrovivo.barro_vivo`, v1.0.0+2)  
**Entorno de ejecución:** Flutter `3.47.2` / Dart `3.13.2` · `flutter_test` + `flutter analyze` · Android SDK (`targetSdk 36`, `minSdk 24`)

---

## 1. Tipos de pruebas seleccionados y ejecutados

Para garantizar la calidad integral de **Barro Vivo** se seleccionaron **4 tipos de pruebas** (superando el mínimo de 3 requerido por la actividad):

1. **Pruebas Funcionales y de Regresión:**
   Validan las reglas de negocio de los módulos HU-01 a HU-09 (inventario, alertas de stock mínimo, secuencia estricta de 5 etapas de producción, mermas con evidencia obligatoria, cálculo de costo unitario con merma prorrateada, catálogo comercial `etapa == terminado && existencia > 0`, carrito y seguimiento por folio `BV-XXXX`).
   - Archivos: `test/features/inventario/`, `test/features/produccion/`, `test/features/mermas/mermas_viewmodel_test.dart`, `test/features/finanzas/finanzas_viewmodel_test.dart`, `test/features/catalogo/catalogo_viewmodel_test.dart`, `test/features/pedidos/pedidos_viewmodel_test.dart`, `test/widget_test.dart`.
2. **Pruebas de Seguridad:**
   Validan control de acceso por roles (`taller` vs `cliente`), protección de rutas (`AppRouter`), rechazo de credenciales inválidas, validación obligatoria de transporte `https://` en `SupabaseService`, validación de entradas en cliente antes de llegar al servidor y sanitización de mensajes de error para no exponer nombres de tablas o políticas RLS.
   - Archivos: `test/features/auth/auth_seguridad_test.dart`, `test/features/mermas/mermas_seguridad_test.dart`.
3. **Pruebas de Interfaz de Usuario (UI Testing), Usabilidad y Compatibilidad:**
   Validan accesibilidad WCAG 2.1 AA (áreas táctiles mínimas de `48 × 48 dp`), soporte de texto ampliado (`TextScaler.linear(1.3)`), ausencia de desbordamientos (`RenderFlex overflow`) en múltiples resoluciones (`320×640`, `360×800`, `800×1280`) y flujos interactivos completos en widgets.
   - Archivos: `test/calidad_usabilidad_rendimiento_test.dart`, `test/features/mermas/mermas_widget_test.dart`, `test/features/finanzas/panel_financiero_widget_test.dart`, `test/features/catalogo/catalogo_widget_test.dart`, `test/features/pedidos/pedidos_widget_test.dart`, `test/features/produccion/lote_card_widget_test.dart`.
4. **Pruebas de Rendimiento y Verificación de Paquete/Instalación:**
   Miden tiempos de carga, renderizado y filtrado de 150 piezas en catálogo (`< 3000 ms` en harness de pruebas), agregación financiera de 150 lotes (`< 100 ms`), análisis estático (`flutter analyze`) y verificación de firma del paquete distribuible (`app-release.aab` con `jarsigner -verify`).

---

## 2. Resultados observados tras la ejecución

- **`flutter analyze`:** `No issues found! (1.8s)` — 0 errores y 0 advertencias estáticas.
- **`flutter test` (suite completa):** **94/94 pruebas aprobadas** en ~3 segundos, sin advertencias ni excepciones.
- **`flutter test -r expanded test/calidad_usabilidad_rendimiento_test.dart`:** **7/7 pruebas nuevas aprobadas** en ~1 segundo (usabilidad `48 dp`, escala de texto `1.3x`, resoluciones `320×640`, `360×800`, `800×1280`, carga de 150 piezas y cálculo de 150 lotes).

---

## 3. Hallazgos encontrados y acciones correctivas aplicadas

| # | Hallazgo detectado | Tipo de prueba | Acción correctiva aplicada | Estado |
| :-: | :--- | :--- | :--- | :--- |
| 1 | En pantalla estrecha (`320×640`), `dragUntilVisible` en `CustomScrollView` dejaba el botón `Insumos consumidos` en la coordenada `Y = 945.5` (fuera del viewport visible) provocando advertencia de `hitTest` al simular el toque en `test/features/mermas/mermas_widget_test.dart`. | UI / Compatibilidad | Se agregó `await tester.ensureVisible(botonInsumos)` antes del `tap` y una aserción explícita (`expect(find.byIcon(Icons.expand_less_rounded), findsOneWidget)`) para confirmar la expansión real del desglose sin advertencias. | Corregido y verificado |
| 2 | El manifiesto `AndroidManifest.xml` declaraba `READ_MEDIA_IMAGES` y `WRITE_EXTERNAL_STORAGE`, lo cual dispara restricciones de la política de Fotos y Videos de Google Play Store aunque `image_picker` usa el selector del sistema (*Photo Picker*) en Android 13+. | Seguridad / Instalación (Play Store) | Se eliminaron `READ_MEDIA_IMAGES` y `WRITE_EXTERNAL_STORAGE` de `android/app/src/main/AndroidManifest.xml`, conservando `CAMERA` y `READ_EXTERNAL_STORAGE` (`maxSdkVersion="32"`). | Corregido y verificado |
| 3 | En pruebas anteriores del módulo comercial (HU-08, commit `f75dc8d`), el botón **Ver Carrito** presentaba restricción de ancho infinito en ciertos layouts y el consecutivo de pedidos requería sincronización. | Funcional / UI | Se corrigió la restricción de ancho en la barra del carrito y se sincronizó el consecutivo de folios `BV-XXXX`, validado con `catalogo_widget_test.dart` y `pedidos_widget_test.dart`. | Corregido y verificado |

---

## 4. Comandos sugeridos para tomar tus capturas de pantalla

Puedes ejecutar estos comandos en la terminal (o desde Android Studio) para tomar las capturas que solicita la actividad:

1. **Captura de la suite completa y pruebas nuevas en consola:**
   ```powershell
   flutter analyze
   flutter test -r expanded test/calidad_usabilidad_rendimiento_test.dart
   flutter test -r expanded test/features/auth/auth_seguridad_test.dart
   flutter test
   ```
2. **Captura de ejecución en emulador Android (`Pixel_8` detectado en el equipo) o dispositivo físico:**
   ```powershell
   flutter emulators --launch Pixel_8
   flutter run --dart-define-from-file=.env
   ```
3. **Captura de verificación del paquete compilado para Play Store:**
   ```powershell
   jarsigner -verify -certs build\app\outputs\bundle\release\app-release.aab
   ```
