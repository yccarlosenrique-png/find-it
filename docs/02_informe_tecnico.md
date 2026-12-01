# Informe técnico — Find It: Objetos Perdidos

| | |
|--------|-------------------|
| **Instituto** | Instituto de Educación Superior Tecnológico Público Jorge Basadre — Tacna |
| **Programa / curso** | Administración de Plataformas y Servicios Web · Aplicaciones Móviles (IV semestre) |
| **Docente** | Jhoan Benito Chite Quispe |
| **Estudiante** | Carlos Enrique Yana Casazola |
| **Código / periodo** | PF-AM-2026 · 2026-II |
| **Versión de la app** | 1.0.0 — `entregables/FindIt.apk` |

---

## 1. Problema

En el I.E.S.T.P. Jorge Basadre se pierden objetos a diario en la biblioteca, las aulas, los laboratorios, la cafetería y el patio: mochilas, audífonos, calculadoras, carnés, llaves y tomatodos. Hoy no hay un canal común para recuperarlos:

- quien pierde algo **no sabe dónde buscar** ni si alguien ya lo encontró;
- quien encuentra un objeto **no sabe a quién devolverlo**; lo deja en secretaría o lo publica en un grupo de WhatsApp donde el aviso se pierde entre otros mensajes;
- la secretaría guarda objetos **sin un registro** que el dueño pueda consultar;
- se pierde **tiempo** preguntando aula por aula, y muchos objetos nunca vuelven a su dueño.

El problema no es la falta de una app, sino la **falta de un registro único, buscable y con contacto directo** entre quien perdió y quien encontró.

**Evidencia:** ver el documento *04 — Evidencia y validación* (entrevistas, observación y validación con usuarios).

## 2. Objetivos

**General:** desarrollar una aplicación móvil en Flutter que permita reportar, buscar y facilitar la devolución de objetos perdidos dentro del instituto.

**Específicos:**

1. Registrar objetos **perdidos y encontrados** con foto, categoría, fecha, hora y lugar.
2. Permitir **buscar** por palabra clave y filtrar por estado y categoría.
3. Ubicar el lugar en un **mapa** y obtener su **dirección** mediante una API REST.
4. **Comunicar** a quien perdió con quien encontró mediante un chat interno.
5. Registrar la **devolución** (Perdido → Encontrado → Devuelto).
6. Mantener los datos disponibles **sin internet** gracias a SQLite.

## 3. Usuarios

| Usuario | Necesidad | Cómo lo resuelve hoy | Qué cambia con Find It |
|---|---|---|---|
| **Estudiante (principal)** | Recuperar rápido lo que perdió | Pregunta en aulas, secretaría y grupos de WhatsApp | Busca en un solo lugar, crea una alerta y chatea con quien lo encontró |
| **Docente** | Devolver objetos olvidados en clase | Los deja en secretaría | Publica una foto y el dueño lo ve al instante |
| **Personal administrativo (secretaría, biblioteca)** | Llevar control de lo que recibe | Cuaderno o memoria | Cada objeto queda registrado con foto, lugar y estado |

## 4. Alcance

**Incluye:** cuentas con correo y contraseña; publicar, ver, editar y eliminar reportes; fotos desde cámara o galería; mapa y dirección del lugar; búsqueda y filtros; chat por objeto; avisos dentro de la app y notificaciones de Android con la app abierta; estados del caso; guardados y modo sin conexión.

**No incluye:** notificaciones push con la app cerrada, versión para iOS, panel web para la secretaría, verificación de identidad del dueño. Se dejan como mejoras futuras (§11).

## 5. Requisitos

### Funcionales
| Código | Requisito |
|--------|-------------------|
| RF01 | Registrarse e iniciar sesión con correo y contraseña; recuperar contraseña. |
| RF02 | Publicar un reporte (perdido/encontrado) con 1 a 4 fotos, título, categoría, fecha, hora, descripción y lugar. |
| RF03 | Ver los reportes recientes y el detalle de cada uno (fotos, datos, mapa, autor). |
| RF04 | Editar y eliminar los reportes propios; eliminar pide confirmación. |
| RF05 | Buscar por palabra clave (sin importar tildes ni mayúsculas) y filtrar por estado y categoría; mostrar mensaje cuando no hay resultados. |
| RF06 | Marcar en el mapa el lugar y mostrar la dirección obtenida de la API REST. |
| RF07 | Contactar al autor por chat; la primera persona que escribe queda como contacto del caso. |
| RF08 | Cambiar el estado: Perdido → Encontrado → Devuelto. |
| RF09 | Recibir avisos de mensajes, coincidencias y alertas de búsqueda. |
| RF10 | Guardar objetos en el teléfono (Guardados) y consultar los datos sin internet. |

### No funcionales
| Código | Requisito |
|--------|-------------------|
| RNF01 | Interfaz en español con Material 3 y la identidad visual de Find It. |
| RNF02 | Estados de carga, error y vacío en las listas. |
| RNF03 | Datos persistentes al cerrar y reabrir la app (SQLite). |
| RNF04 | Sin claves escritas en el código fuente. |
| RNF05 | Solo el autor puede editar o eliminar su publicación (reglas de seguridad). |
| RNF06 | Tipografía incluida en la app (no depende de internet). |

## 6. Solución y flujo principal

1. El usuario inicia sesión y ve los **objetos recientes**.
2. **Busca** su objeto («mochila»). Si no aparece, **crea una alerta** o lo **reporta como perdido**.
3. Quien encuentra un objeto lo **publica** con foto y marca el lugar; la app muestra la **dirección** obtenida de la API.
4. El dueño ve la publicación, toca **Contactar** y coordinan la entrega por **chat**.
5. Al recuperarlo, el autor toca **Marcar devuelto** y el caso pasa a **Devueltos**.

### Diseño de pantallas (maquetas hechas en pen.dev)

| Bienvenida | Inicio | Detalle | Publicar |
|---|---|---|---|
| ![](../diseno/maquetas/02_bienvenida.png) | ![](../diseno/maquetas/04_inicio.png) | ![](../diseno/maquetas/07_detalle.png) | ![](../diseno/maquetas/08_publicar.png) |

Las 12 maquetas están en `diseno/maquetas/`.

### Mapa de navegación

```
Splash ─► Bienvenida ─► Inicio de sesión / Registro
                │
                ▼
   ┌───────── Barra inferior ─────────┐
   Inicio      Publicar     Mis casos     Perfil
     │            │             │            ├─► Guardados
     ├─► Búsqueda │             │            ├─► Manual de ayuda
     ├─► Notificaciones         │            └─► Cerrar sesión
     ▼            ▼             ▼
   Detalle ◄──────┴─────────────┘
     ├─► Mapa completo
     ├─► Editar (autor) · Eliminar (autor, con confirmación)
     └─► Chat (otros usuarios) ─► Marcar devuelto
```

## 7. Arquitectura

```
+------------------ App Flutter (Android) ------------------+
| screens/     pantallas (Inicio, Detalle, Publicar...)     |
| components/  piezas reutilizables (tarjeta, mapa...)      |
| providers/   estado: sesión, publicaciones, chat, avisos  |
| models/      Item, ChatMessage, AppNotification, AppUser  |
| services/    local_db (SQLite), geocoding (API REST),     |
|              local_notifications                          |
+-------+--------------------+--------------------+---------+
        |                    |                    |
  SQLite find_it.db    Firebase (nube)     API REST Nominatim
  (sin internet)       Auth + Firestore    (direcciones)
```

**Flujo de datos de las publicaciones:**

1. Al abrir la app se leen de **SQLite** → aparecen al instante, aun sin internet.
2. **Firestore** envía los cambios en tiempo real → se muestran y se copian a SQLite.
3. Crear, editar, cambiar estado y eliminar se escriben **primero en SQLite** y luego en Firestore. Si no hay conexión, Firestore guarda el cambio y lo envía cuando vuelve la señal.

**¿Por qué SQLite y Firebase a la vez?** SQLite cumple la persistencia local y permite usar la app sin internet (plan B de la demo). Firebase permite que **dos personas distintas** vean las mismas publicaciones y chateen, algo que una base solo local no puede hacer.

### Decisiones técnicas
| Decisión | Motivo |
|--------|-------------------|
| Flutter + Material 3 | Una sola base de código, interfaz moderna, lo exige el curso. |
| `provider` | Manejo de estado simple y suficiente para el tamaño de la app. |
| `go_router` | Rutas con nombre, barra inferior que conserva el estado y protección de pantallas que requieren sesión. |
| OpenStreetMap + Nominatim | Gratis y sin tarjeta de crédito ni clave. |
| Fotos en Firestore (base64, ≤ 800 px) | Firebase Storage exige plan de pago; las fotos se comprimen antes de subir. |
| Configuración de Firebase en `config/firebase.json` | Cumple «sin claves en el código»; se inyecta al compilar. |

## 8. Base de datos

### 8.1 SQLite local — `find_it.db` (`lib/services/local_db.dart`)

**Tabla `items`** — copia local de las publicaciones

| Campo | Tipo | Descripción |
|---|---|---|
| `id` | TEXT **PK** | Identificador único |
| `type` | TEXT | `lost` (lo perdí) / `found` (lo encontré) |
| `status` | TEXT | `lost` / `found` / `returned` |
| `title` | TEXT | Nombre del objeto |
| `description` | TEXT | Señas particulares |
| `category` | TEXT | `tecnologia` / `accesorios` / `documentos` / `otros` |
| `photos` | TEXT | Lista de fotos en JSON |
| `place` | TEXT | Nombre del lugar (ej. Biblioteca) |
| `address` | TEXT | Dirección devuelta por la API REST |
| `lat`, `lng` | REAL | Coordenadas del lugar |
| `date` | INTEGER | Fecha y hora del hecho (milisegundos) |
| `owner_id`, `owner_name`, `owner_email` | TEXT | Autor de la publicación |
| `created_at` | INTEGER | Fecha de publicación |
| `contact_name`, `contact_email` | TEXT | Persona que coordina la devolución |

Índice: `idx_items_owner` sobre `owner_id` (para Mis casos).

**Tabla `saved_items`** — objetos guardados en el teléfono

| Campo | Tipo | Descripción |
|---|---|---|
| `item_id` | TEXT **PK** | Publicación guardada |
| `saved_at` | INTEGER | Cuándo se guardó |

**Operaciones CRUD en SQLite:** `getItems()` (leer), `upsertItem()` (crear/editar), `updateFields()` (cambiar estado), `deleteItem()` (eliminar, en transacción con `saved_items`), `replaceAll()` (sincronizar con la nube), `setSaved()` / `getSavedIds()` (guardados).

### 8.2 Cloud Firestore (nube)
| Colección | Contenido |
|--------|-------------------|
| `users/{uid}` | nombre, correo, teléfono |
| `items/{id}` | mismos campos que la tabla `items` + `keywords` (palabras clave) |
| `chats/{itemId}/messages` | `fromEmail`, `fromName`, `text`, `sentAt` |
| `notifications` | `toEmail`, `kind`, `title`, `body`, `itemId`, `read`, `createdAt` |

**Reglas de seguridad** (`find_it/firestore.rules`): cualquiera puede ver los objetos; solo el autor edita o borra su publicación; el chat solo lo leen el autor y su contacto; cada usuario solo lee sus propios avisos.

## 9. API REST (endpoints)

### 9.1 Nominatim — geocodificación inversa (`lib/services/geocoding_service.dart`)

```
GET https://nominatim.openstreetmap.org/reverse
    ?format=jsonv2&lat=-18.0066&lon=-70.2463&zoom=18&accept-language=es
User-Agent: FindIt/1.0 (proyecto academico
            I.E.S.T.P. Jorge Basadre)
```

Respuesta (resumida):
```json
{
  "display_name": "Óvalo Tupac Amaru, Jesús María, Tacna, Perú",
  "address": {
    "road": "Óvalo Tupac Amaru",
    "suburb": "Jesús María",
    "city": "Tacna"
  }
}
```

**Uso en la app:** al tocar el mapa en *Publicar → Ubicación*, se consulta la dirección y se muestra debajo del mapa; se guarda con la publicación y aparece en el detalle.

**Manejo de estados:**

| Situación | Lo que ve el usuario |
|--------|-------------------|
| Consultando | «Buscando dirección…» con indicador de carga |
| Éxito | La dirección con ícono de señal |
| Sin internet | «Sin conexión: no se pudo obtener la dirección.» + botón Reintentar |
| Error del servidor | «El servicio de direcciones respondió 503.» + Reintentar |
| Demora (> 10 s) | «El servicio tardó demasiado. Inténtalo otra vez.» |

Respeta la política de uso de Nominatim: User-Agent propio, máximo 1 consulta por segundo y caché de resultados.

### 9.2 Otros servicios
- **Teselas de OpenStreetMap** — `https://tile.openstreetmap.org/{z}/{x}/{y}.png` (imagen del mapa).
- **Firebase Authentication y Cloud Firestore** — mediante los paquetes oficiales.

## 10. Pruebas

### 10.1 Pruebas automáticas (`flutter test` — 17 pruebas, todas aprobadas)
| Archivo | Qué prueba |
|--------|-------------------|
| `test/widget_test.dart` | Buscador (tildes, mayúsculas, varias palabras, filtros, sin resultados), validaciones de login, conversión de datos para Firestore |
| `test/local_db_test.dart` | CRUD de SQLite: crear, leer, editar, cambiar estado, guardados, eliminar, sincronizar |
| `test/geocoding_test.dart` | API REST: endpoint correcto, lectura de la respuesta, User-Agent, sin conexión, error 503 |
| `test/publish_form_test.dart` | El formulario Publicar muestra los errores si falta información |

Además, `flutter analyze` no reporta problemas.

### 10.2 Pruebas en Android (capturas en `docs/evidencias/`)
| Prueba | Resultado | Evidencia |
|---------|---------|----------|
| Crear publicación con foto y lugar | ✅ La API devolvió «Óvalo Tupac Amaru, Jesús María, Tacna» | `r_03_mapa_api.png`, `r_05_creado_detalle.png` |
| Editar la descripción | ✅ Se guardó y se ve en el detalle | `r_06_editar.png`, `r_07_editado.png` |
| Eliminar con confirmación | ✅ Pide confirmación y desaparece de la lista | `r_09_confirmar_eliminar.png`, `r_10_eliminado.png` |
| Modo avión + cerrar y reabrir | ✅ La lista sigue visible con aviso «Sin conexión» | `r_08_sin_internet_reabierta.png` |
| Búsqueda y sin resultados | ✅ | `android_04_busqueda.png`, `android_05_sin_resultados.png` |
| Marcar devuelto | ✅ Pasa a la pestaña Devueltos | `android_09…`, `android_10_devueltos.png` |
| Chat entre dos cuentas + aviso | ✅ El mensaje de Lucía llegó a Carlos | `fb_05…` a `fb_08_notificaciones_carlos.png` |

## 11. Conclusiones y mejoras

**Conclusiones**

- Find It centraliza en una sola app el reporte, la búsqueda y la devolución de objetos perdidos del instituto.
- La combinación de **SQLite** (local) y **Firebase** (nube) permite usar la app sin internet y, a la vez, conectar a varias personas.
- La **API REST de Nominatim** mejora la precisión del reporte al traducir un punto del mapa en una dirección.
- Diseñar primero las pantallas en pen.dev agilizó la programación y mantuvo una interfaz coherente.

**Dificultades y aprendizajes**

- Configurar el entorno en Windows (Android SDK, virtualización en la BIOS, emulador).
- Firebase Storage requiere plan de pago: se resolvió comprimiendo las fotos y guardándolas en Firestore.
- Mantener sincronizadas la copia local (SQLite) y la nube sin perder datos al abrir la app sin internet.
- Quitar las claves del código usando un archivo de configuración que se inyecta al compilar.

**Mejoras futuras**

- Notificaciones push con la app cerrada (Cloud Functions).
- Panel web para que secretaría administre los objetos recibidos.
- Códigos QR para pegar en objetos personales.
- Coincidencias automáticas entre reportes de «perdido» y «encontrado».

## 12. Declaración de uso de inteligencia artificial

Durante el proyecto se usaron **herramientas de inteligencia artificial generativa** como apoyo para: maquetar las pantallas en pen.dev, generar y revisar código Flutter, configurar el entorno y Firebase, escribir pruebas automáticas y redactar esta documentación. Las decisiones del problema, los requisitos y la validación con usuarios son del estudiante, quien revisó, probó y puede explicar todo el código entregado.

## 13. Créditos y licencias de terceros
- Flutter, Dart y paquetes de pub.dev listados en `find_it/pubspec.yaml`.
- Mapas © colaboradores de **OpenStreetMap** (licencia ODbL); geocodificación por **Nominatim**.
- Tipografía **Poppins** (SIL Open Font License, `assets/google_fonts/OFL.txt`).
- Firebase (Google) en plan gratuito.
- Fotos de los objetos de demostración generadas con IA en pen.dev.
