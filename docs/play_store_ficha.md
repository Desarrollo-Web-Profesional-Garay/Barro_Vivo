# Guía de Ficha y Publicación en Google Play Console — Barro Vivo

Este documento concentra los textos, respuestas normativas y pasos finales listos para copiar y pegar al dar de alta **Barro Vivo** (`com.barrovivo.barro_vivo`) en **Google Play Console**.

---

## 1. Publicar la Política de Privacidad en una URL pública (GitHub Pages)

El repositorio ya incluye [docs/index.html](index.html) y [docs/politica_privacidad.md](politica_privacidad.md) listos para publicarse sin servidor externo:

1. Sube los cambios recientes a la rama `main` en GitHub (`Desarrollo-Web-Profesional-Garay/Barro_Vivo`).
2. En GitHub, entra a **Settings → Pages**.
3. En **Build and deployment → Source**, elige **Deploy from a branch**.
4. Selecciona rama **`main`** y carpeta **`/docs`**, luego pulsa **Save**.
5. En 1–2 minutos tendrás activas estas dos URLs para Play Console:
   - **URL de Política de Privacidad:** `https://desarrollo-web-profesional-garay.github.io/Barro_Vivo/`
   - **URL de Eliminación de Cuenta:** `https://desarrollo-web-profesional-garay.github.io/Barro_Vivo/#eliminacion-cuenta`

---

## 2. Textos de la Ficha de Play Store (Store Listing)

- **Nombre de la aplicación (máx. 30 caracteres):**  
  `Barro Vivo`
- **Descripción breve (máx. 80 caracteres — 74 usados):**  
  `Gestión integral de inventario, lotes, mermas y pedidos de talavería.`
- **Descripción completa (máx. 4000 caracteres):**

```text
Barro Vivo digitaliza la operación diaria de talleres artesanales de cerámica y talavería tradicional, conectando la producción del taller con los pedidos de sus clientes en una sola plataforma.

PARA EL TALLER Y MAESTRO ARTESANO:
• Inventario de materias primas: controla existencias de arcillas, esmaltes, fritas y pigmentos con alertas automáticas de stock mínimo.
• Control de producción en 5 etapas: gestiona cada lote desde Barro Crudo, Jahuete (1.ª quema), Esmaltado y Decorado a Mano hasta Terminado (2.ª quema), con historial completo de avance.
• Registro de mermas con evidencia: documenta piezas perdidas por etapa y motivo adjuntando fotografía desde cámara o selector del sistema y calculando automáticamente el costo de insumos consumidos.
• Panel financiero y simulador: calcula el costo unitario real con merma prorrateada, visualiza desgloses por categoría y simula márgenes de utilidad.
• Gestión de pedidos del taller: administra solicitudes de clientes y actualiza su progreso hasta la entrega.

PARA CLIENTES Y COMPRADORES:
• Catálogo en tiempo real: explora únicamente piezas terminadas con existencia disponible, filtra por categoría y busca productos fácilmente.
• Carrito y resumen claro: revisa cantidades, subtotal, envío y total antes de confirmar.
• Seguimiento por folio: recibe tu folio consecutivo (BV-XXXX) y consulta el estado de tu pedido en una línea de tiempo clara.

SEGURIDAD Y PRIVACIDAD:
• Autenticación por roles con flujo seguro PKCE.
• Comunicaciones cifradas por HTTPS/TLS y resguardo en la nube con políticas de seguridad a nivel de fila (RLS).
```

- **Categoría sugerida:** `Productividad` o `Negocios` (con etiqueta secundaria de comercio/artesanía).
- **Correo de contacto del desarrollador:** correo institucional o de soporte del equipo que administre la cuenta de Play Console.

---

## 3. Seguridad de los datos (Data Safety) y Clasificación

| Pregunta en Play Console | Respuesta recomendada para Barro Vivo |
| :--- | :--- |
| ¿La app recopila o comparte datos de usuario? | **Sí, recopila** (correo electrónico para cuenta, fotos de mermas subidas voluntariamente por el rol taller y datos operativos/pedidos de la app). **No comparte** datos con terceros. |
| ¿Los datos se cifran en tránsito? | **Sí** (HTTPS/TLS obligatorio; `usesCleartextTraffic="false"`). |
| ¿Los usuarios pueden solicitar la eliminación de datos? | **Sí** (enlace `https://desarrollo-web-profesional-garay.github.io/Barro_Vivo/#eliminacion-cuenta`). |
| ¿Permisos sensibles de galería (`READ_MEDIA_IMAGES`)? | **No requeridos** (la app usa Android Photo Picker en Android 13+ y `CAMERA` solo cuando el usuario captura evidencia). |
| ¿Anuncios en la app? | **No**. |
| Clasificación de contenido (IARC) | **Para todos los públicos** (sin violencia, apuestas ni contenido sensible). |

---

## 4. Activos gráficos y compilación listos

- **Paquete firmado (`.aab`):** `build/app/outputs/bundle/release/app-release.aab` (compilado con `--release --obfuscate --split-debug-info=build/app/outputs/symbols --dart-define-from-file=.env`).
- **Ícono de alta resolución (512 × 512 px):** [assets/icon/app_icon.png](../assets/icon/app_icon.png) (listo para subir directo en Play Console).
- **Pendientes gráficos a generar para Play Console:**
  1. **Gráfico de funciones (Feature Graphic / Banner):** PNG o JPEG de **1024 × 500 px**, sin transparencia.
  2. **Capturas de pantalla de teléfono:** Mínimo 2 a 8 imágenes en relación **9:16** (por ejemplo **1080 × 1920 px**), mostrando las pantallas reales de Login/Bienvenida, Taller (Lotes/Mermas/Finanzas) y Tienda/Pedidos del Cliente.
