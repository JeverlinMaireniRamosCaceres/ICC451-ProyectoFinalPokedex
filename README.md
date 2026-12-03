# Pokédex Flutter

App en Flutter que muestra el catálogo de Pokémon con la API GraphQL de PokeAPI. Funciona con y sin internet, porque los datos se guardan en una base local y la pantalla siempre lee de ahí.

**Integrantes** Jeverlin Ramos y Esmery Vásquez

## Cómo ejecutarlo

```bash
flutter pub get
dart run build_runner build
flutter run
```

## Tecnologías

- **dio** para las consultas GraphQL
- **drift** para la base de datos local
- **flutter_riverpod** para el estado
- **connectivity_plus** para detectar la red
- **cached_network_image** para las imágenes sin conexión

## Arquitectura

- **presentation**, las pantallas y el estado
- **domain**, las entidades y el contrato del repositorio
- **data**, la API, la base local y la sincronización

## Sincronización

La app pide los Pokémon a PokeAPI de 20 en 20, los guarda en la base local y la pantalla se actualiza sola. El avance se guarda en la tabla SyncMetadata, así continúa donde quedó aunque se cierre la app.

## Decisiones

Están en el adr.

## Pruebas de la defensa

### PA-08 API caída con red activa
La dirección de la API se define en lib/core/network/api_config.dart y se puede cambiar al correr la app. Para simular que la API no responde aunque haya internet, se corre con una dirección que no existe

flutter run --dart-define=API_URL=https://graphql.pokeapi.co/no-existe

El indicador muestra Servicio no disponible, en la consola se ven los reintentos con backoff y el catálogo sigue mostrando los datos guardados. Para volver a la normalidad se corre con flutter run sin nada más

### PA-16 Datos del catálogo alterados localmente
El inspector de base de datos es la extensión de Drift en Flutter DevTools. Se corre la app con flutter run, se abre el enlace de DevTools que imprime la consola y se entra a la pestaña drift

Para alterar un dato se toca el botón con el ícono de bicho en el catálogo, que solo aparece en modo debug y cambia el nombre de Bulbasaur a alterado. Al abrir su detalle, al reiniciar la app o en la siguiente revisión, el nombre vuelve a ser bulbasaur
