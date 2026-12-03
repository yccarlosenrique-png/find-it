# Anexo A — Ficha del proyecto

**Aplicaciones Móviles** · Docente: Jhoan Benito Chite Quispe · PF-AM-2026 · 2026-II

| Campo | Contenido |
|------------|------------------------------------|
| **Título del proyecto** | **Find It – Objetos Perdidos** («¡Encuéntralo, recupéralo y devuélvelo!») |
| **Integrante y DNI** | Carlos Enrique Yana Casazola — DNI (en la ficha impresa) |
| **Problema local** | En el I.E.S.T.P. Jorge Basadre (Tacna) se pierden mochilas, audífonos, carnés y llaves en aulas, biblioteca y cafetería. No hay un registro común: los avisos se pierden en grupos de WhatsApp o quedan en secretaría sin que el dueño se entere. |
| **Evidencia del problema** | [COMPLETAR: 3 entrevistas — estudiante, docente, secretaría — con fechas, y observación de avisos en grupos del instituto] |
| **Usuarios beneficiarios** | Estudiantes (principal); docentes y personal de secretaría y biblioteca. |
| **Solución propuesta** | App para reportar objetos perdidos o encontrados con foto y lugar en el mapa, buscarlos, contactar por chat a quien los publicó y marcarlos como devueltos. Funciona sin internet. |
| **Pantallas principales** | Inicio · Búsqueda · Detalle · Publicar/Editar · Mapa · Mis casos · Chat · Notificaciones · Perfil (14 en total, Material 3). |
| **Entidad y operaciones CRUD** | **Publicación.** Crear: Publicar · Leer: Inicio, búsqueda y detalle · Actualizar: Editar y cambiar estado (Perdido → Encontrado → Devuelto) · Eliminar: con confirmación. |
| **Tablas y campos** | **SQLite find_it.db** — *items*: id (TEXT, PK), type, status, title, description, category, photos, place, address, lat y lng (REAL), date y created_at (INTEGER), owner, contact · *saved_items*: item_id (PK), saved_at. Nube: Firebase Firestore. |
| **API a consumir** | **Nominatim (OpenStreetMap)** — GET nominatim.openstreetmap.org/reverse?lat=…&lon=… → dirección del lugar marcado en el mapa. |
| **Tecnologías y paquetes** | Flutter + Dart, Material 3 · sqflite · http · Firebase Auth y Firestore · provider · go_router · flutter_map · image_picker · flutter_local_notifications. |
| **Repositorio / APK / fecha** | Repositorio: github.com/yccarlosenrique-png/find-it · APK: en Releases (v1.0.2) · Entrega: semana 16, 10 de diciembre de 2026 |
| **Observaciones** | Uso de IA como apoyo, declarado en el informe técnico §12. |
