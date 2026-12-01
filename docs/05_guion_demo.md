# Guion de la demo (Anexo C) — 8 a 10 minutos, desde el celular

> **Regla:** la app debe abrir y funcionar **en tu teléfono**. No se acepta emulador ni video.
> Si no inicia → 0 en los criterios 3 y 5.

## Antes de entrar (el día anterior y 15 min antes)

- [ ] APK instalado en el celular y abierto al menos una vez.
- [ ] Sesión iniciada con `carlos.yana@jbasadre.edu.pe` (contraseña en `docs/cuentas_demo.md`).
- [ ] Batería cargada, **cable de datos** en la mochila y datos móviles activos (por si falla el wifi).
- [ ] Una foto de un objeto lista en la galería (o un objeto real para fotografiar).
- [ ] Segunda cuenta (Lucía) abierta en otro celular o lista para iniciar sesión, para mostrar el chat.
- [ ] Capturas de `docs/evidencias/` a mano como **plan B**.
- [ ] Este guion impreso o en otra pantalla.

---

## 1. Problema y usuarios — 2 min

> «En el instituto se pierden mochilas, audífonos, carnés y llaves todos los días. Hoy, si pierdes algo,
> preguntas aula por aula o publicas en WhatsApp y el aviso se pierde. Quien encuentra algo no sabe a quién
> devolverlo. Entrevisté a `[N]` personas: `[dato clave de la evidencia]`.
> Find It es un registro único, buscable y con contacto directo entre quien perdió y quien encontró.
> Lo usan estudiantes, docentes y personal de secretaría.»

## 2. Demo en el teléfono — 3 min

| Paso | Qué haces | Qué dices |
|--|------------|------------|
| 1 | Abre la app → **Inicio** | «Estos son los objetos recientes; arriba, el resumen.» |
| 2 | Busca **mochila**, luego **paraguas rojo** | «Busca sin importar tildes. Si no hay nada, puedo crear una alerta.» |
| 3 | **CREAR:** Publicar → Lo encontré → foto → datos → Ubicación (toca el mapa) | «Aquí la app consume la **API REST de Nominatim**: convierte el punto en la dirección.» |
| 4 | Publicar reporte → se abre el **detalle** (**LEER**) | «Se guarda en **SQLite** del teléfono y en la nube.» |
| 5 | **EDITAR:** lápiz → cambia la descripción → Guardar | «Solo el autor puede editar.» |
| 6 | **ELIMINAR:** tacho → confirmación → Eliminar | «Pide confirmación porque no se puede deshacer.» |
| 7 | **PERSISTENCIA:** activa **modo avión**, cierra la app desde recientes y ábrela | «Sin internet los datos siguen: vienen de **SQLite**.» → desactiva el modo avión |
| 8 | *(Si sobra tiempo)* Contactar → chat, y en Mis casos **Marcar devuelto** | «El dueño recibe el aviso y el caso pasa a Devueltos.» |

## 3. Arquitectura y datos — 2 min

- **Pantallas:** 14, con Material 3 y barra inferior (mostrar maquetas de pen.dev si preguntan).
- **SQLite `find_it.db`:** tabla `items` (PK `id`, tipos TEXT/REAL/INTEGER) y `saved_items`. Copia local para usar sin internet.
- **API REST:** `GET nominatim.openstreetmap.org/reverse?lat=..&lon=..` → dirección; manejo de carga, error y sin conexión.
- **Firebase:** Authentication (cuentas) y Firestore (para que varias personas vean lo mismo y chateen).
- **Código:** carpetas `screens`, `components`, `models`, `services`; **sin claves** en el código (`config/firebase.json`).
- **Pruebas:** 17 pruebas automáticas (`flutter test`).

## 4. Dificultades y aprendizajes — 1 min

- Configurar Android y el emulador (activar la virtualización en la BIOS).
- Firebase Storage es de pago → fotos comprimidas guardadas en Firestore.
- Sincronizar SQLite con la nube sin perder datos al abrir sin internet.
- Aprendí a consumir una API REST respetando sus reglas (User-Agent, 1 consulta por segundo).

## 5. Preguntas — 2 min (respuestas preparadas)

| Pregunta posible | Respuesta corta |
|---|---|
| ¿Por qué SQLite **y** Firebase? | SQLite: persistencia local y modo sin conexión. Firebase: compartir datos entre usuarios y chat. |
| ¿Qué tabla y clave primaria usas? | `items`, PK `id` (TEXT); también `saved_items`, PK `item_id`. |
| ¿Qué API consumes y cómo manejas errores? | Nominatim; si no hay internet o falla, muestra el mensaje y un botón Reintentar. |
| ¿Cómo funciona la búsqueda? | Normaliza el texto (minúsculas, sin tildes) y exige que todas las palabras aparezcan en título, descripción, lugar o categoría. |
| ¿Cómo proteges la información? | Reglas de Firestore: solo el autor edita/borra; el chat solo lo leen los dos involucrados; correo y teléfono no se muestran. |
| ¿Dónde están las claves? | En `config/firebase.json`, fuera del repositorio; se inyectan al compilar con `--dart-define-from-file`. |
| ¿Usaste IA? | Sí, como apoyo, declarado en el informe. Explicar cualquier archivo que pidan (ej. `local_db.dart`). |
| ¿Qué mejorarías? | Push con la app cerrada, panel web para secretaría, códigos QR, coincidencias automáticas. |

## Plan B
- **Sin internet:** la lista y el detalle funcionan desde SQLite; explica que publicar se sincroniza al volver la señal.
- **La app no abre:** reinstala desde el cable (`adb install -r FindIt.apk`) o desde el archivo en el celular.
- **Falla la API:** muestra que la app avisa del error y deja publicar con el nombre del lugar.
