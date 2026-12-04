# Pokédex Flutter

App en Flutter que muestra el catálogo de Pokémon con la API GraphQL de PokeAPI. Funciona con y sin internet, porque los datos se guardan en una base local y la pantalla siempre lee de ahí.

**Integrantes** Jeverlin Ramos y Esmery Vásquez

## Requisitos de ejecución

- Flutter con Dart 3.13.5 o superior
- Android Studio con un emulador o un teléfono Android
- Internet en la primera ejecución, para descargar el catálogo

## Cómo ejecutarlo

```bash
flutter pub get
dart run build_runner build
flutter run
```

## Tecnologías y justificación

- **dio** hace las consultas GraphQL por POST, con timeouts definidos una sola vez
- **drift** es la base de datos local sobre SQLite, con tablas tipadas, transacciones y Streams que actualizan la pantalla sola
- **drift_flutter** y **path_provider** abren la base en el teléfono
- **flutter_riverpod** maneja el estado e inyecta las dependencias
- **connectivity_plus** detecta si hay red, y un ping a la API confirma si responde
- **cached_network_image** y **flutter_cache_manager** guardan las imágenes para verlas sin conexión
- **shared_preferences** guarda la búsqueda, los filtros y el orden entre sesiones
- **share_plus** comparte la Pokémon Card

## Arquitectura

- **presentation**, las pantallas y el estado
- **domain**, las entidades y el contrato del repositorio
- **data**, la API, la base local y la sincronización

## Estructura del proyecto

```
lib/
  app/        navegación y tema
  core/       base de datos, red, errores, caché de imágenes y widgets compartidos
  features/
    pokemon/  catálogo, detalle y sincronización
    favorites/
    trivia/
```

## Estrategia Offline-First

La base local es la fuente de verdad. Las pantallas nunca leen de la API, solo observan la base con Streams. Cuando la API está disponible, la app descarga y guarda los datos sin bloquear la interfaz, y la pantalla se actualiza sola.

## GraphQL y paginación

Hay dos consultas. CatalogoPokemon pide el catálogo de 20 en 20 con limit y offset, solo con los campos que se usan. DetallePokemon pide un Pokémon por id con habilidades, movimientos, evoluciones, formas y shiny. Todas las peticiones pasan por un solo método que hace el POST y traduce los errores.

## Sincronización

La app pide los Pokémon a PokeAPI de 20 en 20, los guarda en la base local y la pantalla se actualiza sola. El avance se guarda en la tabla SyncMetadata, así continúa donde quedó aunque se cierre la app.

Si una petición falla, se reintenta hasta 3 veces esperando 1 y luego 2 segundos. Al iniciar, al volver la conexión y cada 10 minutos se vuelve a descargar todo lo guardado y se sobrescribe, así cualquier dato alterado en la base local vuelve a ser el de PokeAPI. Al abrir el detalle pasa lo mismo con ese Pokémon.

## Persistencia local

La base usa Drift. Tiene tablas para el catálogo, los tipos, las estadísticas, el detalle, la sincronización, los favoritos y la trivia. Los favoritos y la trivia están separados del catálogo, por eso la sincronización nunca los toca. Las imágenes se guardan en una caché de archivos con límite de tamaño.

## Gestión de conectividad

ConnectivityMonitor combina la red del teléfono con un ping a la API. El indicador está en todas las pantallas y muestra Conectado, Sin conexión, Servicio no disponible o Sincronizando, con texto, ícono y color. Debajo dice si los datos son remotos o locales y cuando fue la última actualización.

## Funcionalidades adicionales

- Pokémon Card para compartir como imagen
- Trivia en español e inglés con logros y ranking
- Versión shiny y selector de formas en el detalle
- Debilidades y resistencias calculadas sin conexión
- Accesibilidad con Semantics, contraste y texto al 200 %

## Decisiones

Están en docs/adr/adrProyectoFinal.md.

## Pruebas de la defensa

### PA-08 API caída con red activa
La dirección de la API se define en lib/core/network/api_config.dart y se puede cambiar al correr la app. Para simular que la API no responde aunque haya internet, se corre con una dirección que no existe

flutter run --dart-define=API_URL=https://graphql.pokeapi.co/no-existe

El indicador muestra Servicio no disponible, en la consola se ven los reintentos con backoff y el catálogo sigue mostrando los datos guardados. Para volver a la normalidad se corre con flutter run sin nada más

### PA-16 Datos del catálogo alterados localmente
El inspector de base de datos es la extensión de Drift en Flutter DevTools. Se corre la app con flutter run, se abre el enlace de DevTools que imprime la consola y se entra a la pestaña drift

Para alterar un dato se toca el botón con el ícono de bicho en el catálogo, que solo aparece en modo debug y cambia el nombre de Bulbasaur a alterado. Al abrir su detalle, al reiniciar la app o en la siguiente revisión, el nombre vuelve a ser bulbasaur

## Capturas

### Pantallas principales

Catálogo, detalle, favoritos y trivia

<img src="https://github.com/user-attachments/assets/97286b38-e90e-4e43-bad1-40d21fe4e6de" width="220"> <img src="https://github.com/user-attachments/assets/50270e8d-9eb0-4ea7-83ce-e40135d2cb88" width="220"> <img src="https://github.com/user-attachments/assets/af718064-52fd-4490-a4f2-39e2113729f8" width="220"> <img src="https://github.com/user-attachments/assets/d00ec7e4-a792-4eb8-b72f-c2ba3ce26182" width="220">

### Indicador de conectividad

Conectado, Sin conexión, Sincronizando y Servicio no disponible

<img src="https://github.com/user-attachments/assets/97286b38-e90e-4e43-bad1-40d21fe4e6de" width="220"> <img src="https://github.com/user-attachments/assets/198194a0-de0a-452b-b5ad-074927c9fc84" width="220"> <img src="https://github.com/user-attachments/assets/2e776fee-3785-41e3-9144-47af908398f8" width="220"> <img src="https://github.com/user-attachments/assets/33a372f5-c614-4ae7-9ac5-0f69ed198758" width="220">

## Limitaciones conocidas

- El catálogo completo solo está disponible sin conexión después de descargarlo con internet
- Con el catálogo incompleto, la búsqueda y los filtros solo incluyen lo descargado
- Si la API cae sin que cambie la red, el indicador puede tardar hasta 2 minutos en notarlo
- El detalle de un Pokémon solo está sin conexión si se abrió antes con internet
- La API está en versión beta y sus campos podrían cambiar

## Uso de inteligencia artificial

Usamos Claude como apoyo para entender conceptos, revisar errores y proponer partes del código
