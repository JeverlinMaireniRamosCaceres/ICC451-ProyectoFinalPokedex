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
- **Screen y Page**, cada pantalla se divide en un Screen, que es el único que conoce Riverpod, y una Page, que solo dibuja lo que recibe y avisa con callbacks
- **Providers**, construyen la base, los data sources y los repositorios, y entregan cada repositorio con el tipo del contrato del dominio. Los que usan varias funcionalidades están en `lib/core/providers/`
- **Colores**, los widgets leen los colores del tema con `context.colores`, y la clase `Paleta` solo se usa para construir el tema

## Estructura del proyecto

```
lib/
  app/        pantalla principal, inicio e introducción
  core/       base de datos, red, errores, caché de imágenes, providers, tema y widgets compartidos
  features/
    pokemon/  catálogo, detalle, favoritos y sincronización
    trivia/   juego, ranking y logros
```

## Estrategia Offline-First

La base local es la fuente de verdad. Las pantallas nunca leen de la API, solo observan la base con Streams. Cuando la API está disponible, la app descarga y guarda los datos sin bloquear la interfaz, y la pantalla se actualiza sola.

## GraphQL y paginación

Hay dos consultas. CatalogoPokemon pide el catálogo de 20 en 20 con limit y offset, solo con los campos que se usan. DetallePokemon pide un Pokémon por id con habilidades, movimientos, evoluciones, formas y shiny. Todas las peticiones pasan por un solo método que hace el POST y traduce los errores.

## Sincronización

La app pide los Pokémon a PokeAPI de 20 en 20, los guarda en la base local y la pantalla se actualiza sola. El avance se guarda en la tabla SyncMetadata, así continúa donde quedó aunque se cierre la app.

Si una petición falla, se reintenta hasta 3 veces esperando 1 y luego 2 segundos. Al iniciar, al volver la conexión y cada 30 minutos se vuelve a descargar todo lo guardado y se sobrescribe, así cualquier dato alterado en la base local vuelve a ser el de PokeAPI. Al abrir el detalle pasa lo mismo con ese Pokémon.

Los datos del catálogo se consideran desactualizados después de 30 minutos desde la última sincronización exitosa, que se guarda en lastSuccessAt y se muestra en el indicador. Por eso se revisan cada 30 minutos mientras la API está disponible, y al iniciar, al volver la conexión y al abrir un detalle. El usuario también puede actualizar a mano deslizando hacia abajo en el catálogo.

## Persistencia local

La base usa Drift. Tiene tablas para el catálogo, los tipos, las estadísticas, el detalle, la sincronización, los favoritos y la trivia. Los favoritos y la trivia están separados del catálogo, por eso la sincronización nunca los toca. Las imágenes se guardan en una caché de archivos con límite de tamaño. Los datos del usuario están en `user_data_tables.dart`, con las tablas Favorites, TriviaResults (una fila por partida) y TriviaAnswers (una fila por pregunta). La partida y sus respuestas se guardan en una sola transacción. La versión del esquema es 3 y cada migración es independiente, así que se llega a ella desde cualquier versión anterior sin perder datos. El idioma de la trivia y si ya se vio la introducción también se guardan en SharedPreferences.

## Gestión de conectividad

ConnectivityMonitor combina la red del teléfono con un ping a la API. El indicador está en todas las pantallas y muestra Conectado, Sin conexión, Servicio no disponible o Sincronizando, con texto, ícono y color. Debajo dice si los datos son remotos o locales y cuando fue la última actualización.

## Funcionalidades adicionales

- Pokémon Card para compartir como imagen
- Trivia en español e inglés, que funciona sin conexión cuando hay al menos 10 Pokémon con su imagen guardada. Cada partida tiene 10 preguntas con 4 opciones y 15 segundos, y se ganan 100 puntos por acierto más un bono de hasta 50 por rapidez.
- Logros de la trivia. Primeros pasos al jugar una partida, En racha al acertar 5 seguidas, Partida perfecta al acertar las 10 y Veterano al jugar 10 partidas
- Versión shiny y selector de formas en el detalle
- Debilidades y resistencias calculadas sin conexión
- Accesibilidad con Semantics, contraste y texto al 200 %
- Animaciones como el Hero entre la tarjeta y el detalle, que se desactivan si el teléfono tiene las animaciones apagadas
- Introducción animada la primera vez que se abre la app, que se puede volver a ver desde el botón de ayuda del inicio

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
- Si la API cae sin que cambie la red, el indicador puede tardar hasta 5 minutos en notarlo
- El detalle de un Pokémon solo está sin conexión si se abrió antes con internet, o si es un favorito, porque estos descargan su detalle y sus imágenes solos
- La API está en versión beta y sus campos podrían cambiar
- Solo la trivia es bilingüe, el resto de la app está en español
- La app tiene un solo tema, oscuro, y no sigue el modo claro u oscuro del teléfono
- La trivia necesita al menos 10 Pokémon con imagen guardada, así que una instalación nueva sin conexión no puede jugar
- En el panel de ubicación, la región es la de origen del Pokémon y los juegos se deducen de los movimientos registrados

### Otras capturas
El resto de las capturas están en la carpeta `docs/capturas/`:
- 10 a 17: la trivia (ranking, preguntas, resultado, inglés y datos insuficientes)
- 18 a 24: introducción, filtros, detalle, favoritos vacío y compartir la carta
- 25 a 29: la app con el texto al 200 %

## Uso de inteligencia artificial

Usamos Claude como apoyo para entender conceptos, revisar errores y proponer partes del código
