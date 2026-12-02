# Find It – Objetos Perdidos

> «¡Encuéntralo, recupéralo y devuélvelo!»

App móvil en **Flutter** para reportar, buscar y recuperar objetos perdidos en el
I.E.S.T.P. Jorge Basadre (Tacna). Proyecto final del curso **Aplicaciones Móviles** (PF-AM-2026).

**Autor:** Carlos Enrique Yana Casazola · **Docente:** Jhoan Benito Chite Quispe

## Descargar
**[📱 Descargar FindIt.apk (Android 7 o superior)](https://github.com/yccarlosenrique-png/find-it/releases/latest/download/FindIt.apk)**

Ábrelo en el celular y, si Android lo pide, permite instalar apps de origen desconocido.

## Funciones
- Publicar, ver, **editar** y **eliminar** reportes de objetos perdidos o encontrados (con foto y lugar en el mapa).
- Búsqueda por palabra clave y filtros por estado y categoría.
- **SQLite** (`find_it.db`): los datos se ven sin internet y al reabrir la app.
- **API REST Nominatim** (OpenStreetMap): dirección del lugar marcado en el mapa.
- Chat entre quien perdió y quien encontró, avisos y estado Perdido → Encontrado → Devuelto.
- Firebase Authentication y Cloud Firestore.

## Estructura
| Carpeta | Contenido |
|---|---|
| `find_it/` | Código de la app (`lib/screens`, `components`, `models`, `services`, `providers`) y pruebas (`test/`) |
| `docs/` | Informe técnico, manual de usuario, ficha (Anexo A), guion de la demo y capturas |
| `diseno/` | Maquetas de las pantallas hechas en pen.dev |
| `entregables/documentacion/` | Los documentos en Word |

## Compilar
La configuración de Firebase **no está en el repositorio**. Copia `find_it/config/firebase.example.json`
como `find_it/config/firebase.json`, completa los datos de tu proyecto de Firebase y ejecuta:

```bash
cd find_it
flutter pub get
flutter test
flutter build apk --release --dart-define-from-file=config/firebase.json
```

## Uso de IA
Se usaron herramientas de inteligencia artificial como apoyo, según lo permite el curso (ver `docs/02_informe_tecnico.md`, §12).

## Créditos
Mapas © colaboradores de OpenStreetMap (ODbL) · Geocodificación: Nominatim · Tipografía Poppins (SIL OFL).
