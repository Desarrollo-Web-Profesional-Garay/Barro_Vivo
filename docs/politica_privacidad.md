# Política de Privacidad — Barro Vivo

**Última actualización:** Diciembre de 2026  
**Aplicación:** Barro Vivo (`com.barrovivo.barro_vivo`)  
**Responsable del proyecto:** Equipo de desarrollo Barro Vivo (Dolores Hidalgo, Guanajuato, México)

---

## 1. Información que recopilamos

Barro Vivo recopila únicamente los datos estrictamente necesarios para el funcionamiento operativo, productivo y comercial de la plataforma:

- **Datos de cuenta y autenticación:** Correo electrónico, contraseña (gestionada mediante hash seguro en el servidor de Supabase Auth) y rol asignado (`taller` o `cliente`).
- **Datos operativos y comerciales:** Inventario de materias primas, lotes de producción, registros de mermas, análisis financieros del taller y pedidos realizados por clientes (folios y estados de entrega).
- **Evidencia fotográfica de mermas (rol Taller):** Fotografías capturadas con la cámara o seleccionadas mediante el selector del sistema (*Android Photo Picker*) al documentar piezas dañadas.

La aplicación **no** recopila datos bancarios, tarjetas de crédito, ubicación GPS precisa ni contactos del dispositivo.

---

## 2. Uso de la información y permisos del dispositivo

- **Acceso a Internet (`INTERNET`):** Sincronización cifrada (`HTTPS` / `TLS`) con el backend en Supabase.
- **Cámara (`CAMERA`):** Captura voluntaria de evidencia fotográfica cuando el usuario del taller registra una merma.
- **Selector de fotos del sistema:** En Android 13 y superiores se utiliza el selector nativo del sistema (*Photo Picker*), por lo que la aplicación no solicita acceso general a toda la galería multimedia (`READ_MEDIA_IMAGES`).

---

## 3. Almacenamiento, seguridad y terceros

- Los datos se almacenan en infraestructura en la nube de **Supabase** (PostgreSQL y Supabase Storage) con políticas de **Seguridad a Nivel de Fila (RLS)** y flujo de autenticación **PKCE**.
- Todas las comunicaciones viajan cifradas mediante **HTTPS**. El manifiesto de Android bloquea explícitamente el tráfico en texto plano (`usesCleartextTraffic="false"`) y deshabilita respaldos locales no cifrados (`allowBackup="false"`).
- **No vendemos, alquilamos ni compartimos** datos personales con terceros con fines publicitarios o comerciales.

---

## 4. Retención y eliminación de cuenta y datos

El usuario puede solicitar la eliminación de su cuenta y los datos asociados enviando una solicitud al correo de soporte del taller o mediante el repositorio oficial del proyecto (`https://github.com/Desarrollo-Web-Profesional-Garay/Barro_Vivo`), indicando el correo registrado en la aplicación. Una vez verificada la identidad del titular, la cuenta y sus registros personales se eliminarán en un plazo máximo de 15 días hábiles.

---

## 5. Contacto

Para dudas sobre privacidad, seguridad o ejercicio de derechos sobre sus datos, contacte al equipo responsable a través del repositorio del proyecto:  
`https://github.com/Desarrollo-Web-Profesional-Garay/Barro_Vivo`
