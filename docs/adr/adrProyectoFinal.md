[ADR - Proyecto Final.md](https://github.com/user-attachments/files/34943930/ADR.-.Proyecto.Final.md)
***ADR-001:** Modelo de datos local con Drift*

***Contexto:***

La aplicación debe funcionar sin conexión, así que necesita una base local estructurada que sea la fuente de verdad de la interfaz. Esa base tiene que guardar el catálogo, soportar búsqueda, filtros y orden sin conexión, y guardar aparte los datos del usuario (favoritos, puntuaciones), que no tienen equivalente remoto y no se pueden perder cuando el catálogo se sincroniza. También hace falta que la interfaz se actualice sola cuando la base cambia, que las escrituras no dejen datos parciales ante una interrupción, y que sincronizar varias veces no genere duplicados.

La entrega final pide mostrar las estadísticas base en el detalle, ordenar el catálogo por el total de estadísticas sin conexión y mostrar el artwork oficial en el detalle. Por eso esos datos se decidieron antes del avance.

***Decisión:***

Se usó Drift sobre SQLite, con las siguientes tablas:

* *Pokemons:* el catálogo, con el id de PokeAPI como clave primaria. Guarda imageUrl (el sprite, que usa el catálogo), artworkUrl (la imagen oficial, que usará el detalle), generationId y baseStatTotal (la suma de las 6 estadísticas base).   
* *Types:* los tipos de Pokémon. PokemonTypes: relación entre Pokémon y tipos, con clave compuesta (pokemonId, typeId) y una columna slot que indica si es el tipo principal o el secundario.   
* *PokemonStats:* las 6 estadísticas base de cada Pokémon, con clave compuesta (pokemonId, statName).   
* *Favorites:* favoritos del usuario, en una tabla aparte.   
* *SyncMetadata:* última sincronización exitosa, estado y siguiente offset por recurso. 

***Puntos clave:***

* Se usa el id de PokeAPI como clave primaria, porque es estable entre sincronizaciones y permite hacer upsert sin duplicar.   
    
* Favorites y SyncMetadata están separadas del catálogo, para que la sincronización nunca las modifique. Las tablas están en tres archivos por tema: catálogo, usuario y sincronización.   
    
* Se crearon índices sobre name, nationalDexNumber, generationId y baseStatTotal, que son los campos de búsqueda, orden y filtro sin conexión.   
    
* baseStatTotal se guarda ya calculado en la tabla de Pokémon. Así ordenar por total es un orden simple sobre un índice, sin sumar las estadísticas con un join en cada consulta. El catálogo tampoco necesita leer las 6 estadísticas, solo el detalle.   
    
* artworkUrl se guarda aparte de imageUrl. El catálogo usa el sprite porque pesa mucho menos y permite guardar en caché todo el catálogo para verlo sin conexión (ADR-003). El detalle usa el artwork y, si falta, el sprite.   
    
* generationId se guarda desde ahora, para no tener que hacer una migración al agregar el filtro por generación.   
    
* upsertPokemons vive en PokemonLocalDataSource, recibe List\<Pokemon\> y corre en una transacción con batch. Antes de insertar borra los tipos y las estadísticas de esos Pokémon, para que la base quede igual que PokeAPI si cambian.  
    
* AppDatabase solo tiene las tablas, la versión del esquema y la conexión. Acepta un ejecutor opcional por constructor, para poder usar una base en memoria en pruebas.   
    
* Se usa @DataClassName (PokemonRow, TypeRow, PokemonTypeRow, PokemonStatRow) para que las clases generadas por Drift no choquen con las entidades del dominio ni con Type de Dart. 


  
***Alternativas consideradas***

* Una caché de respuestas HTTP: no permite búsquedas ni filtros nuevos sin conexión, y no guarda datos del usuario  
* SQLite directo con sqflite: funciona, pero sin Streams reactivos ni tablas tipadas habría que escribir más código y la interfaz no se actualizaría sola.  
* Calcular el total de estadísticas con un SUM en cada consulta: evita una columna repetida, pero cada orden por total tendría que hacer un join y sumar. Se prefirió la columna ya calculada.   
* Guardar las estadísticas como 6 columnas de la tabla de Pokémon: serían columnas fijas. Se prefirió una tabla aparte, que sigue el Diagrama 6 y permite agregar otras estadísticas sin cambiar la tabla principal. 

***Consecuencias***

*Positivas:*

La interfaz observa Streams de la base y se actualiza sola.  
Las escrituras son atómicas, y una interrupción no deja datos parciales.  
Sincronizar varias veces no duplica registros.  
Los favoritos no se ven afectados por la sincronización.  
Las búsquedas, filtros y orden por nombre, número, generación y total funcionan sin conexión.   
El detalle ya tiene de dónde sacar el artwork y las estadísticas sin cambiar el esquema. 

*Negativas:*

Drift necesita generar código con build\_runner, y hay que volver a correrlo cada vez que cambia una tabla.  
Cambiar el esquema obliga a subir schemaVersion y escribir una migración.  
baseStatTotal es un dato repetido, porque se puede calcular desde PokemonStats.   
Si alguien cambia una estadística sin recalcular el total, quedan desincronizados. Por eso el total se calcula en un solo lugar (el mapper de DTOs) y siempre se guarda junto con las estadísticas dentro de la misma transacción.  
Se guardan las estadísticas de los 1025 Pokémon aunque la lista no las use, y eso ocupa más espacio.

***ADR-002***: *Consulta GraphQL del catálogo y estrategia de paginación* 

***Contexto:*** 

La aplicación necesita obtener el catálogo de Pokémon desde PokeAPI para guardarlo en la base de datos local. El catálogo tiene 1025 Pokémon en su forma principal. Para cada uno, la lista necesita el nombre, el número de Pokédex, los tipos y la imagen. 

Además, la entrega final pide filtrar por generación y ordenar por el total de estadísticas sin conexión, por lo que los datos deben estar guardados localmente.

PokeAPI ofrece un endpoint GraphQL gratuito en *https\://graphql.pokeapi.co/v1beta2*. 

Este endpoint solo acepta peticiones POST y tiene límite de tasa, por lo que no conviene hacer muchas peticiones seguidas.

***Decisión:*** 

Se usó una sola consulta en GraphQL, llamada *CatalogoPokemon*, con paginación por limit y offset:

query CatalogoPokemon(\$limit: Int\!, \$offset: Int\!) {  
  pokemon(  
    limit: \$limit  
    offset: \$offset  
    order\_by: { id: asc }  
    where: { is\_default: { \_eq: true } }  
  ) {  
    id  
    name  
    pokemon\_species\_id  
    pokemontypes(order\_by: { slot: asc }) {  
      slot  
      type { id name }  
    }  
    pokemonsprites {  
      sprite: sprites(path: "front\_default")  
      artwork: sprites(path: "other.official-artwork.front\_default")  
    }  
    pokemonspecy {  
      generation\_id  
    }  
    pokemonstats {  
      base\_stat  
      stat { name }  
    }  
  }  
  pokemon\_aggregate(where: { is\_default: { \_eq: true } }) {  
    aggregate { count }  
  }  
}

***Puntos claves de la decisión:*** 

* Páginas de 20 Pokémon. Las páginas se piden a medida que el usuario hace scroll, no todas de una vez.  
    
* order\_by: { id: asc } garantiza un orden estable, para que las páginas no se mezclen entre peticiones.  
    
* is\_default: true trae solo la forma principal de cada Pokémon. Las formas regionales y variantes se consultarán en el detalle.  
    
* sprites(path: ...) extrae solo las dos URLs de imagen necesarias, en lugar del JSON completo con todos los sprites.  
    
* generation\_id y pokemonstats se incluyen desde ahora para permitir el filtro por generación y el orden por estadísticas sin conexión, sin tener que cambiar el modelo de datos después.  
    
* pokemon\_aggregate devuelve el total de Pokémon disponibles, para saber si el catálogo local está completo.  
    
* Variables \$limit y \$offset, para reutilizar la misma consulta en todas las páginas.

***Alternativas consideradas***

* Se descartó porque obtener los tipos, la imagen y las estadísticas de cada Pokémon requiere una petición por Pokémon, y devuelve muchos campos que no se usan. GraphQL trae todo lo necesario de 20 Pokémon en una sola petición.  
    
* Descargar los 1025 Pokémon en una sola petición. Se descartó por el límite de tasa de la API, el tamaño de la respuesta y porque bloquearía la primera carga.  
    
* Paginación por clave (where id mayor que el último id). Es más resistente si la API agrega registros intermedios, pero para un catálogo que cambia muy poco, offset es más simple y suficiente. Los posibles duplicados se evitan con el upsert por id.  
    
* Traer el campo sprites completo. Se descartó porque es un JSON grande con decenas de URLs, cuando la app solo usa dos.

***Consecuencias***

*Positivas:*

* Una petición trae todos los datos de 20 Pokémon, sin pedir de más.  
    
* El filtro por generación y el orden por estadísticas funcionarán sin conexión.  
    
* Con el total de Pokémon se puede avisar al usuario si el catálogo local está incompleto.

*Negativas:*

* Cada respuesta es más pesada por incluir las estadísticas.  
    
* Si la API agregara Pokémon en medio del orden, offset podría desplazar páginas. Se mitiga con el upsert por id.  
    
* El endpoint está en versión beta (v1beta2), así que los nombres de los campos podrían cambiar en el futuro.

***ADR-003:*** *DTOs para la respuesta de la API*

***Contexto***

La consulta *CatalogoPokemon* devuelve un JSON con una estructura que depende de PokeAPI. Algunas partes son incómodas de usar. Los sprites llegan dentro de una lista aunque haya un solo elemento, los tipos vienen anidados dentro de pokemontypes.type, la especie se llama pokemonspecy y varios campos pueden venir null. 

La arquitectura del proyecto exige que la capa de datos tenga DTOs y mapeadores, y que no exponga DTOs a la presentación. Además, el JSON debe leerse de forma segura para que un campo faltante no haga fallar la aplicación.

***Decisión***

Se crearon DTOs escritos a mano, con un constructor *fromJson*, en *lib/features/pokemon/data/dtos/pokemon\_dto.dart*. Hay una clase por cada parte de la respuesta.

* PokemonPageDto representa la respuesta completa, con la lista de Pokémon de la página y el total disponible (totalCount).  
    
* PokemonDto representa un Pokémon.  
    
* PokemonTypeDto representa un tipo, con su slot.  
    
* PokemonStatDto representa una estadística base.

Los DTOs siguen estas reglas.

* Respetan la estructura del JSON y solo lo convierten en objetos de Dart. No tienen lógica de la aplicación.  
    
* Los campos que pueden faltar (sprite, artwork, generationId) son opcionales (String?, int?).  
    
* Si una lista no llega, se usa una lista vacía en lugar de fallar.  
    
* Los nombres se adaptan a la convención de Dart, por ejemplo pokemon\_species\_id pasa a speciesId.  
    
* Los DTOs solo se usan dentro de la capa de datos. Un mapper los convierte en la entidad Pokemon del dominio, que es lo que usan la base local y las pantallas.

El mapper está en lib/features/pokemon/data/mappers/pokemon\_dto\_mapper.dart y se implementa con extensiones de Dart (toEntity() y toEntities()), para no modificar las clases DTO. Al convertir los datos se aplican estas reglas.

* speciesId pasa a nationalDexNumber, y typeId y typeName pasan a la entidad PokemonType.  
* Los tipos se ordenan por slot, para que el tipo principal quede siempre primero. La consulta ya los pide en ese orden, pero se ordenan de nuevo como protección.  
* Para imageUrl se usa el sprite y, si no existe, el artwork oficial. Se prefiere el sprite porque pesa mucho menos, lo que permite guardar en caché las imágenes de todo el catálogo para verlas sin conexión. El artwork queda para la pantalla de detalle.  
* Las estadísticas todavía no se convierten, porque la entidad Pokemon aún no tiene un campo para ellas.

El mapper que convierte las filas de la base de datos en entidades es un archivo distinto (pokemon\_row\_mapper.dart), para que cada uno conozca un solo formato externo.

***Alternativas consideradas***

* Usar el JSON directamente (Map de String a dynamic) en el resto de la app. Se descartó porque los errores de nombres de campos solo aparecerían al ejecutar, y cualquier cambio en la API obligaría a modificar pantallas y base de datos.  
    
* Convertir el JSON directamente en la entidad Pokemon. Se descartó porque mezclaría el formato de PokeAPI con el dominio. Si la API cambia, el dominio no debe enterarse.  
    
* Generar los DTOs con json\_serializable o freezed. Reducen código repetido, pero requieren anotaciones y ejecutar build\_runner. Con cuatro clases pequeñas, escribirlas a mano es más simple y más fácil de explicar en la defensa.  
    
* Generar tipos desde el esquema GraphQL (por ejemplo con graphql\_codegen). Da tipos exactos, pero agrega dependencia de herramientas y del esquema v1beta2, que todavía es beta.

***Consecuencias***

*Ventajas*

* Si PokeAPI cambia el nombre o la forma de un campo, solo se modifican el DTO y el mapper.  
    
* Los datos faltantes no hacen fallar la aplicación.  
    
* Se cumple la separación de capas, ya que la presentación nunca ve un DTO.

*Desventajas*

* Hay más código que escribir y mantener, porque cada campo nuevo de la consulta debe agregarse a mano en el DTO.  
    
* Hace falta un paso más (el mapper) para llegar a la entidad del dominio.  
* Un error de tipo en el fromJson (por ejemplo esperar int y recibir String) solo se detecta al ejecutar. Se mitiga probando con respuestas reales de la API.


***ADR-004:*** *Cliente HTTP y data source remoto*

***Contexto***

La aplicación necesita enviar la consulta *CatalogoPokemon* a la API GraphQL de PokeAPI, en graphql.pokeapi.co/v1beta2. Esta API solo acepta peticiones POST y tiene límite de tasa.

El proyecto exige que las peticiones de red tengan un timeout explícito, para que la aplicación no quede esperando indefinidamente si la API no responde. También es necesario distinguir entre dos tipos de fallo, cuando no hay conexión o la petición no llega a tiempo, y cuando la API sí responde pero con una respuesta que no se puede usar. Esta diferencia será necesaria para el indicador de conectividad.

Además, en GraphQL una petición fallida puede llegar con código HTTP 200 y el error dentro del JSON, en el campo errors. Y puede llegar una respuesta con datos y errores a la vez (errores parciales).

Por último, la base de datos local es la única fuente de verdad de la aplicación, así que la capa remota no debe guardar su propia caché de los datos.

***Decisión***

Se creó la clase PokemonRemoteDataSource en *lib/features/pokemon/data/datasources/remote/*, que usa el paquete dio para las peticiones.

* El método fetchPokemonPage(limit, offset) envía la consulta por POST con sus variables y devuelve un PokemonPageDto.  
    
* Se configuran connectTimeout y receiveTimeout de 10 segundos.  
    
* Cada consulta se imprime en consola con debugPrint, para poder mostrarla durante la demostración.  
    
* Si la respuesta no trae data, se lanza una PokemonApiException con el mensaje del primer error que envió la API.  
    
* Si la respuesta trae data y errors a la vez, se registran los errores en consola y se usan los datos que sí llegaron.  
    
* Los fallos de red (sin conexión, timeout) no se capturan aquí. Los lanza dio como DioException, y el repositorio decidirá cómo tratarlos.  
    
* La instancia de Dio se puede pasar desde fuera por el constructor (inyección de dependencias), lo que permite usar otra configuración en las pruebas.


***Alternativas consideradas***

* Paquete http. Es más simple, pero el timeout se configura en cada petición por separado y no tiene interceptores. Se descartó porque dio permite definir los timeouts una sola vez y facilita agregar reintentos más adelante.  
    
* Cliente GraphQL completo (graphql\_flutter o graphql). Ofrece consultas tipadas y manejo de errores incluido, pero trae su propia caché de respuestas. Se descartó porque podría confundirse con la persistencia, y el proyecto exige que la base local sea la única fuente de verdad.  
    
* Generación de código desde el esquema (ferry o graphql\_codegen). Da tipos exactos, pero agrega herramientas de compilación y depende de un esquema que todavía está en versión beta.  
* Dejar el timeout por defecto. Se descartó porque el proyecto pide un timeout explícito, y sin él la aplicación podría quedar esperando mucho tiempo si la API no responde.

***Consecuencias***

*Ventajas*

* Los timeouts se definen en un solo lugar y aplican a todas las peticiones.  
    
* Se distinguen los fallos de red de los fallos de la API, lo que permite mostrar el estado correcto en el indicador.  
    
* Los errores parciales no hacen perder los datos que sí llegaron.  
    
* Se puede mostrar la consulta enviada durante la defensa.  
    
* La clase se puede probar pasándole otra instancia de Dio.

*Desventajas*

* Se agrega una dependencia externa al proyecto.  
    
* Todavía no hay reintentos. Se agregarán con backoff exponencial como parte de la estrategia de sincronización.  
    
* Un timeout de 10 segundos puede sentirse largo con una red lenta, pero como la sincronización ocurre en segundo plano, no bloquea la interfaz.  
    
* El repositorio tendrá que traducir DioException y PokemonApiException a errores del dominio, para que la presentación no dependa de dio.

***ADR-005:*** *Estrategia de sincronización del catálogo*

***Contexto***

La aplicación es Offline-First. La interfaz solo lee de la base de datos local, que es la fuente de verdad, y PokeAPI es la fuente autoritativa de los datos del catálogo. Hace falta una forma de llevar los datos de la API a la base local que cumpla varias condiciones.

* No debe bloquear la interfaz mientras descarga.  
* No debe crear Pokémon duplicados aunque una página se pida varias veces.  
* Debe recordar hasta dónde llegó, incluso después de cerrar la app, para continuar desde ahí.  
* No debe dejar datos a medias si la red se corta durante una escritura.  
* No debe ejecutar dos sincronizaciones del mismo recurso a la vez.  
* No debe tocar los datos propios del usuario, como los favoritos.

El catálogo tiene 1025 Pokémon y la API tiene límite de peticiones, así que no conviene descargarlo todo de una vez (ADR-002).

***Decisión***

Creamos la clase PokemonSyncCoordinator en lib/features/pokemon/data/sync/. Usa el data source remoto (ADR-004) para pedir páginas, el mapper (ADR-003) para convertirlas en entidades y el upsertPokemons del data source local para guardarlas. La sincronización es unidireccional, de la API hacia la base local.

* Páginas de 20 Pokémon. El método fetchNextPage() pide la siguiente página pendiente. Lo usarán el scroll infinito y el botón Reintentar.  
* Refresco al abrir la app. El método refreshCatalog() vuelve a pedir la primera página para actualizar lo primero que ve el usuario. Se llamará sin esperar su resultado, para que la pantalla muestre de inmediato los datos locales.  
* Avance guardado en la tabla SyncMetadata. Se guardan el siguiente offset (nextOffset), la fecha de la última sincronización exitosa (lastSuccessAt) y el estado (idle, syncing, complete o error), con la clave pokemon\_catalog.  
* El avance nunca retrocede. Al refrescar la primera página, nextOffset se mantiene en el valor más alto alcanzado.  
* Una transacción por página. Los Pokémon y la actualización de SyncMetadata se guardan en la misma transacción. Si algo falla, no se guarda ninguno de los dos.  
* Upsert por id. upsertPokemons inserta o actualiza cada Pokémon según su id, así que pedir una página otra vez la actualiza en lugar de duplicarla.  
* Control de concurrencia. Si se pide una sincronización mientras otra está en curso, se devuelve la que ya está corriendo en lugar de empezar una nueva.  
* Fin del catálogo. Cuando nextOffset alcanza el total que informa la API, el estado pasa a complete y fetchNextPage() deja de hacer peticiones.  
* Errores. Si una petición falla, el estado pasa a error, el avance no cambia y el error se propaga para que la interfaz pueda ofrecer Reintentar.  
* Favoritos separados. Los favoritos viven en su propia tabla, que la sincronización no toca.

***Alternativas consideradas***

* Descargar todo el catálogo al iniciar. Se descartó porque son 52 peticiones seguidas, lo que choca con el límite de la API y hace esperar mucho en la primera apertura.  
    
* Sincronizar en segundo plano con el sistema operativo (por ejemplo con WorkManager). Permite actualizar con la app cerrada, pero agrega configuración específica de cada plataforma. Para el avance basta con sincronizar mientras la app está abierta.  
    
* Guardar el avance solo en memoria. Se descartó porque al cerrar la app se perdería y habría que empezar desde el principio.  
    
* Guardar los Pokémon y el avance por separado. Se descartó porque, si la app se cierra entre las dos escrituras, el avance podría apuntar a páginas que no se guardaron.  
    
* Reiniciar el offset en cada refresco. Se descartó porque obligaría a volver a descargar todo el catálogo cada vez que se abre la app.  
    
* Cancelar la sincronización en curso al pedir otra. Se descartó porque podría dejar peticiones a medias. Reutilizar la que ya corre es más simple y seguro.

***Consecuencias***

*Ventajas*

* La interfaz nunca espera a la red, porque siempre muestra lo que hay en la base local.  
* Pedir la misma página varias veces no crea duplicados.  
* La descarga continúa donde quedó, incluso después de cerrar la app.  
* Una página nunca queda guardada a medias.  
* Se respeta el límite de la API, porque solo se piden páginas cuando hacen falta.

*Desventajas*

* El catálogo completo solo está disponible sin conexión después de que el usuario haya recorrido todas las páginas con conexión.  
* El refresco solo actualiza la primera página. Los cambios de la API en páginas ya descargadas no se ven hasta volver a pedirlas.  
* Todavía no hay reintentos automáticos con backoff exponencial. Se agregarán para la entrega final.  
* El estado Sincronizando del indicador todavía no está conectado al coordinador. Se conectará cuando esté listo el monitor de conectividad.  
* La detección y restauración de datos alterados en la base local (OF-19) todavía no está implementada.

***ADR-006*** *Monitor de conectividad e indicador global*

***Contexto***

La aplicación debe informar en todo momento el estado de la conexión con un indicador visible. El proyecto distingue cuatro estados, Online, Offline, Servicio no disponible y Sincronizando.

Saber si el teléfono tiene Wi-Fi o datos móviles no basta. Puede haber red y que PokeAPI no responda, por ejemplo si el servidor está caído o muy lento. Por eso hace falta comprobar la disponibilidad real de la API y no solo la presencia de red.

Además, el indicador no debe parpadear cuando la red cambia varias veces seguidas, las comprobaciones no deben gastar el límite de peticiones de la API y el indicador debe ser accesible, sin depender solo del color y con contraste suficiente.

***Decisión***

Creamos la clase ConnectivityMonitor en lib/core/network/, junto al enum ConnectivityStatus con los cuatro estados.

* El paquete connectivity_plus indica si hay alguna red. Si la hay, se envía a PokeAPI la consulta GraphQL más pequeña posible, { __typename }, con un timeout de 5 segundos. Sin red el estado es Offline, con red y sin respuesta de la API es Servicio no disponible y con ambas es Online.

* Si el ping falla, se repite una vez. Al abrir la app el ping coincide con la primera sincronización y a veces tardaba más de 5 segundos, lo que mostraba un Servicio no disponible falso por un momento.

* Si la red cambia varias veces seguidas, solo se evalúa el último cambio.

* Detecta cuando la API cae o vuelve aunque la red no cambie. No es más frecuente para no gastar el límite de peticiones.

* El coordinador de sincronización avisa al monitor con cambiarSincronizando (ADR-005). Si hay conexión y se está sincronizando, el estado es Sincronizando.

* El monitor no emite nada hasta terminar su primera comprobación, para no mostrar Sin conexión por un instante al abrir la app.

* El estado se publica en un Stream únicamente cuando cambia, para no redibujar el indicador sin motivo.

El widget ConnectivityIndicator, en lib/core/widgets/, escucha ese Stream con un StreamBuilder y muestra para cada estado un texto, un icono y un color, así que el estado no depende solo del color. Usa Semantics con liveRegion, para que el lector de pantalla anuncie los cambios, y excludeSemantics, para que no lea dos veces el mismo texto. Los colores son el tono 300 de cada color (verde, rojo, naranja y azul), que se leen bien sobre el fondo oscuro de la app.

El indicador se muestra en la barra superior de todas las pantallas principales (inicio, catálogo, favoritos, trivia y detalle). Con texto grande se achica para caber en la barra, sin perder información (RNF-ACC-04).

El comportamiento se verificó en el emulador. Al activar el modo avión el estado pasó de Online a Offline, al desactivarlo volvió a Online después de confirmar con el ping que la API responde, y durante cada descarga de página se mostró Sincronizando. Servicio no disponible se verificó lanzando la app con una dirección de API que no responde, y los cuatro estados se vieron también con el texto al 200%.

***Alternativas consideradas***

* Usar solo connectivity_plus. Se descartó porque solo indica si hay red, no si la API responde, y no permitiría distinguir Offline de Servicio no disponible.

* Hacer ping a otro sitio, como un buscador. Se descartó porque confirma que hay internet, pero no que PokeAPI esté disponible.

* Comprobar la API cada pocos segundos. Detectaría los cambios más rápido, pero gastaría el límite de peticiones de la API sin necesidad.

* Deducir el estado solo de los resultados de la sincronización. No requiere peticiones extra, pero no detectaría que la API volvió mientras el usuario no pida datos nuevos.

* Mostrar el estado con un mensaje temporal (SnackBar). Se descartó porque el proyecto pide un indicador visible en todo momento, no un aviso que desaparece.

***Consecuencias***

*Ventajas*

* Se distingue la falta de red de la caída de la API.

* El indicador no parpadea con cambios rápidos de red ni con un ping lento al abrir la app.

* Se respeta el límite de peticiones de la API.

* El indicador es accesible para lectores de pantalla y no depende solo del color.

* El coordinador y el monitor no se conocen entre sí, así que cada uno se puede cambiar o probar por separado.

*Desventajas*

* Si la API cae o vuelve sin que cambie la red, el indicador puede tardar hasta 2 minutos en reflejarlo.

* Las comprobaciones agregan algunas peticiones a la API.

* Un segundo intento hace que detectar una caída real tarde unos segundos más.

* Para simular la caída de la API con la red activa se lanza la app con --dart-define=API_URL apuntando a una dirección que no responde (api_config.dart), por lo que hay que relanzar la app para cambiar de estado.

***ADR-007*****:** *Lectura del catálogo, repositorio y estado de pantalla* 

***Contexto***

La interfaz debe observar solo la base local. Los widgets no pueden acceder a Drift ni a GraphQL, y el dominio no puede depender de la infraestructura. Además, las pantallas necesitan estados explícitos de carga, éxito, vacío y error.

La consulta del catálogo usa un join entre Pokémon, tipos y la tabla que los une, así que devuelve una fila por cada tipo de cada Pokémon. Un Pokémon con dos tipos aparece dos veces.

También hay un problema con el estado vacío. Una lista vacía puede significar tres cosas distintas: la app está descargando por primera vez, la descarga falló, o de verdad no hay datos. Si la pantalla solo mira la lista, las tres se ven igual, y en la primera ejecución saldría «vacío» mientras se descarga.

***Decisión***

AppDatabase solo tiene tablas, versión y conexión. Las consultas del catálogo están en PokemonLocalDataSource, dentro de features/pokemon/data/datasources/local. Así core no importa entidades de una funcionalidad, y la fuente local queda en la capa Data, como en el Diagrama 4\. 

watchCatalog() usa un solo join con leftOuterJoin, ordenado por número de Pokédex y por slot. El leftOuterJoin evita que un Pokémon sin tipos desaparezca. 

El data source agrupa las filas en una lista de PokemonWithTypes en una sola pasada con un Map. Saber que el join repite filas es un detalle de cómo se consulta la base, y esa capa ya conoce Drift. 

Hay dos mappers separados, el de DTOs convierte lo que viene de la API, y el de filas convierte lo que viene de la base. Cada uno conoce un solo formato externo, y ninguno recibe AppDatabase. 

PokemonRepositoryImpl implementa el contrato del dominio y devuelve entidades Pokemon. Recibe el data source local y el coordinador de sincronización por constructor. 

El estado del sync también se observa desde la base. El data source expone watchSyncMetadata(), que lee la tabla sync\_metadata como un Stream. El contrato del dominio tiene watchSyncState(), que devuelve un SyncState (idle, syncing, complete, error). 

SyncState es un enum del dominio, definido en el mismo archivo que el contrato PokemonRepository, porque solo existe para ser lo que devuelve ese método. El repositorio traduce los strings que guarda la base ("syncing", "complete", etc.) a ese enum, así la presentación nunca conoce nombres de columnas ni valores de Drift. 

El data source recibe la clave del recurso por parámetro. El coordinador ya importa al data source, y si el data source importara al coordinador quedaría un import circular. 

El estado de pantalla es CatalogState, una clase sealed con cuatro casos: cargando, éxito, vacío y error. Un provider combina la lista con el SyncState de esta forma:   
Si la lista tiene Pokémon, con cualquier estado del sync, la pantalla muestra la lista.   
Si la lista está vacía y el sync está en idle o syncing, la pantalla muestra Cargando.   
Si la lista está vacía y el sync está en error, la pantalla muestra el error con "Reintentar".   
Si la lista está vacía y el sync está en complete, la pantalla muestra Vacío. 

Con datos locales siempre se muestra la lista, aunque el sync falle. Un error remoto nunca tapa ni borra lo que ya está guardado. 

CatalogPage solo dibuja: recibe el estado y los callbacks onRetry y onLoadMore por parámetro. Solo CatalogScreen conoce Riverpod. 

Riverpod se usa con un provider por pieza (base, data sources, coordinador, repositorio, Streams y estado). El repositorio se expone con el tipo del contrato, no de la clase concreta. 

***Alternativas consideradas***

* Dejar las consultas dentro de AppDatabase. Es más corto, pero obliga a core a importar entidades de una funcionalidad.  
    
* Un mapper que reciba AppDatabase como parámetro. Funciona, pero acopla el mapper a toda la base y lo hace difícil de probar.  
    
* Una consulta por Pokémon para traer sus tipos. Es el problema N+1. Con 20 o más tarjetas se nota.  
    
* Usar AsyncValue directo en la pantalla. Es menos código, pero no tiene un estado vacío, y la rúbrica pide estados modelados explícitamente.  
    
* Que la pantalla use directamente los strings de SyncStatus. El dominio y la presentación quedarían dependiendo de la capa Data. Se prefirió un enum propio del dominio.

***Consecuencias***

*Ventajas*

* La presentación solo ve entidades del dominio y estados propios. Nunca ve Drift, DTOs ni excepciones de red.  
    
* La primera ejecución muestra "cargando" y no "vacío" mientras se descarga, y un fallo con la base vacía muestra el error con "Reintentar".  
    
* Si cambia la forma de la consulta, solo se tocan el data source y su mapper.  
    
* El switch sobre un tipo sealed obliga a cubrir todos los estados.  
    
* Todo lo que ve la pantalla viene de la base local, también el estado del sync

*Desventajas*

Hay más archivos y más piezas que una solución directa. watchCatalog() vuelve a emitir todo el catálogo (unas 1025 filas) cada vez que se escribe una página durante la sincronización. Es aceptable para el avance. Cuando se agreguen búsqueda y filtros, se acotará con where en SQL. 

CatalogState repite parte de lo que ya hace AsyncValue. 

sync\_metadata solo guarda que hubo un error, no de qué tipo. Por eso, con la base vacía, el mensaje de error es genérico. La traducción de excepciones a Failure (timeout, sin red, límite de tasa) sigue pendiente para la entrega final. 

Sin conexión, en una instalación nueva, la pantalla muestra el error con "Reintentar" y no el estado vacío. Explica qué pasó y sugiere una acción, pero no es literalmente el estado vacío. Si se quiere el vacío, es cambiar un caso del provider. 

***ADR-008*** *Reintentos con backoff y errores diferenciados*

***Contexto***

La entrega final pide reintentos con backoff exponencial y límite de intentos según OF-15 y RNF-RES-02, y mensajes que distingan sin red, tiempo agotado y error de la API según RNF-RES-05.

***Decisión***

* _obtenerConReintentos en el coordinador pide cada página hasta 3 veces, esperando 1 y luego 2 segundos.
* _convertirError en el remote datasource convierte el DioException en NetworkFailure, TimeoutFailure, RateLimitFailure, GraphQLFailure o UnknownFailure.
* La pantalla de error muestra el mensaje del último error, y si ya hay datos se muestra un SnackBar.

***Alternativas consideradas***

* Reintentar sin esperar o sin límite. Gasta el límite de peticiones de la API.

***Consecuencias***

*Positivas*

Los fallos pasajeros se recuperan solos y el usuario sabe qué pasó.

*Negativas*

Con la API caída, la sincronización tarda unos segundos más en fallar.

***ADR-009*** *Sincronización automática y restauración de datos alterados*

***Contexto***

La app debe sincronizar sola al volver la conexión según OF-12, y restaurar los datos del catálogo alterados en la base local al iniciar, al reconectar, al abrir el detalle y cada cierto tiempo, sin tocar los datos del usuario según OF-19 a OF-21.

***Decisión***

Se restaura por sobrescritura en cada actualización, que el enunciado acepta en PS-12.

* revisarCatalogo vuelve a descargar de 100 en 100 todo lo guardado y lo sobrescribe con el upsert, sin mover el avance.
* En main.dart, sincronizar llama a actualizarCatalogo y revisarCatalogo al iniciar, al volver la conexión y cada 10 minutos.
* Al abrir el detalle también se sobrescribe la fila de ese Pokémon en el catálogo.
* * El usuario puede actualizar a mano deslizando hacia abajo en el catálogo

***Alternativas consideradas***

* Comparar campo por campo. Es mucho más código y PokeAPI no da versiones.

***Consecuencias***

*Positivas*

Los datos alterados vuelven a ser los de PokeAPI. Los favoritos y la trivia no se tocan porque están en otras tablas.

*Negativas*

Se descargan datos que quizá no cambiaron.

***ADR-010*** *Detalle del Pokémon y su almacenamiento*

***Contexto***

El detalle necesita habilidades, evoluciones, movimientos, peso, altura, grupos huevo, formas y shiny según RF-DET, y debe verse sin conexión. La sección 11.2 permite ajustar la normalización del Diagrama 6 con justificación.

***Decisión***

* Una segunda query, detallePokemonQuery, pide un Pokémon por id. Sirve también para las formas.
* Se guarda en una sola tabla, PokemonDetails. Los datos simples van en columnas y las listas como texto JSON. El esquema subió a la versión 2.
* detalleProvider muestra lo guardado y al mismo tiempo pide la versión de la API.

***Alternativas consideradas***

* Una tabla por lista, como el Diagrama 6. Son unas cuatro tablas más con joins, y estas listas siempre se leen completas por id, nunca se filtra por ellas.

***Consecuencias***

*Positivas*

Menos tablas y menos código. Leer un detalle es leer una sola fila.

*Negativas*

No se puede filtrar por habilidad o movimiento con SQL.

***ADR-011*** *Debilidades, resistencias e inmunidades*

***Contexto***

El detalle debe mostrar el multiplicador de daño de cada tipo de ataque, con ×4, ×2, ×0.5, ×0.25 y ×0 según RF-DET-06, sin conexión.

***Decisión***

La tabla oficial de tipos está escrita en domain/type_effectiveness.dart. calcularEfectividad multiplica los valores de cada tipo de ataque contra los tipos del Pokémon.

***Alternativas consideradas***

* Pedir la tabla a PokeAPI. Necesita otra query, otra tabla y otra sincronización para un dato que no cambia.

***Consecuencias***

*Positivas*

Funciona sin conexión desde la primera ejecución.

*Negativas*

Si el juego cambiara la tabla de tipos, habría que cambiar el código.

***ADR-012*** *Búsqueda, filtros, orden y su conservación*

***Contexto***

El catálogo debe buscar por nombre con debounce, filtrar por tipo y generación y ordenar por número, nombre y total, sin conexión, conservando esas opciones al cerrar la app según RF-CAT-03 y RF-FIL-01 a RF-FIL-05.

***Decisión***

* Todo se aplica en la consulta de la base, en observarCatalogo. La búsqueda usa LIKE, el tipo usa una subconsulta con IN para no perder el otro tipo del Pokémon, y el orden usa el enum OrdenCatalogo.
* BusquedaNotifier espera 400 ms sin escribir antes de buscar.
* Las opciones se guardan con shared_preferences y se cargan en main antes de abrir la app.
* Si el catálogo no está completo, la pantalla muestra un aviso.

***Alternativas consideradas***

* Filtrar en memoria. Carga todo el catálogo para mostrar una parte.
* Guardar las opciones en Drift. Necesita otra tabla y otra migración para pocos valores.

***Consecuencias***

*Positivas*

Funciona sin conexión y no hace una consulta por cada letra.

*Negativas*

Con el catálogo incompleto, los resultados solo incluyen lo descargado.

***ADR-013*** *Procedencia y vigencia en el indicador*

***Contexto***

El indicador debe mostrar si los datos son locales o remotos y cuándo se actualizaron según IND-04.

***Decisión***

Debajo del estado se muestra Datos remotos si la API está disponible, o Datos locales si no, junto con la hora de lastSuccessAt. revisarCatalogo también actualiza esa hora.

***Alternativas consideradas***

* Guardar la fecha por cada Pokémon. El indicador es global y necesita un solo valor.

***Consecuencias***

*Positivas*

El usuario sabe de dónde vienen los datos y qué tan recientes son.

*Negativas*

La hora es la del catálogo, no la de cada detalle.

***ADR-014*** *Mecanismos para las pruebas de aceptación*

***Contexto***

PA-08 pide simular la API caída con la red activa, y PA-16 pide un inspector de base de datos y alterar un dato del catálogo.

***Decisión***

* PA-08. La URL de la API está en lib/core/network/api_config.dart y se puede cambiar con dart-define. Para la prueba se usa una URL que no existe.
* PA-16. El inspector es la extensión de Drift en Flutter DevTools. Para alterar un dato hay un botón que solo existe en modo debug y cambia el nombre de Bulbasaur.

***Alternativas consideradas***

* Un interruptor en la app para simular la caída. Agrega lógica de prueba al código real.
* El Database Inspector de Android Studio. No ve la base de Drift.

***Consecuencias***

*Positivas*

Las dos pruebas se hacen en vivo y el fallo de la API es real.

*Negativas*

Para PA-08 hay que volver a correr la app con el comando.

***ADR-015*** *Trivia de siluetas que funciona sin conexión*

***Contexto***

La entrega final pide que la trivia siga funcionando sin conexión cuando sus datos están disponibles. El juego consiste en adivinar el Pokémon por su silueta.

Los Pokémon (nombre y sprite) ya están en la base local, pero las imágenes no están en la base, sino en la caché de imágenes del disco. Tener la URL en la base no garantiza que la imagen esté descargada, y con pocas imágenes en caché el juego mostraría siluetas vacías o repetidas. Además, la trivia no debe modificar el catálogo, que le pertenece a la sincronización.

***Decisión***

* Se creó la funcionalidad en lib/features/trivia/, con la misma separación en capas del resto de la app (domain, data y presentation).

* Las reglas del juego están en un solo archivo, domain/reglas_trivia.dart. Tiene las constantes (10 preguntas por partida, 15 segundos por pregunta, 4 opciones, mínimo de 10 Pokémon para jugar, 100 puntos por acierto más un bono de hasta 50 según la rapidez) y funciones puras que no dependen de Flutter ni de la base (puntosDe, mejorRacha y armarPreguntas). armarPreguntas recibe el generador Random por parámetro, así se puede probar con un resultado conocido.

* TriviaLocalDataSource lee de la tabla de Pokémon solo los que tienen imageUrl, y es de solo lectura: nunca escribe en el catálogo. La trivia tiene su propia entidad, TriviaPokemon, con solo lo que el juego usa (id, nombre e imagen).

* La silueta no usa una imagen aparte. Se toma el sprite que ya está en la caché y se pinta de negro con ColorFiltered (BlendMode.srcIn), que pinta solo donde la imagen no es transparente. Al responder se muestra el sprite con sus colores. La transición se desactiva si el teléfono tiene las animaciones apagadas.

* Para jugar hacen falta al menos 10 Pokémon con el sprite ya guardado en la caché. Se comprueba contra la caché real (getFileFromCache del gestor de imágenes) y no solo contra la base. Si no se llega al mínimo, se muestra una pantalla que explica el motivo, indica cuántos Pokémon están listos ("3 de 10 Pokémon listos") y ofrece Reintentar.

* Para llegar al mínimo sin que el usuario recorra el catálogo, precargaTriviaProvider descarga hasta 30 sprites a la caché al abrir la app y cada vez que vuelve la conexión. Observa el contador de reconexión, igual que la sincronización de favoritos.

* El estado de la partida (fase, pregunta actual, segundos restantes y puntaje) vive en PartidaNotifier, de Riverpod. La pantalla se divide en TriviaScreen, la única que conoce Riverpod, y TriviaPage, que solo dibuja.

***Alternativas consideradas***

* Descargar una imagen de silueta aparte para cada Pokémon. Se descartó porque duplicaría las imágenes, y sin conexión no estarían.

* Usar el artwork oficial. Se descartó porque pesa mucho más y solo se descarga al abrir el detalle de cada Pokémon.

* Comprobar solo en la base si hay suficientes Pokémon. Se descartó porque la base puede tener las URL sin que las imágenes estén descargadas, y el juego empezaría con siluetas vacías.

* Reutilizar la entidad Pokemon del catálogo. Se descartó porque la trivia solo necesita tres campos y no necesita cargar tipos ni estadísticas.

***Consecuencias***

*Positivas*

* La trivia funciona sin conexión cuando hay imágenes suficientes en caché.

* La trivia nunca modifica el catálogo.

* Las reglas están en un solo lugar y se pueden explicar y probar sin la interfaz.

* El usuario ve por qué no puede jugar y qué hacer, en lugar de una pantalla vacía.

*Negativas*

* Una instalación nueva sin conexión no puede jugar hasta que se hayan descargado al menos 10 sprites.

* La caché de imágenes se limita por cantidad (PS-08). Si expulsa sprites, el conteo baja y la trivia puede pedir conexión de nuevo.

***ADR-016*** *Resultados, ranking y logros de la trivia*

***Contexto***

La trivia debe guardar el puntaje de cada partida, mostrar un ranking local y desbloquear logros con reglas documentadas. Estos datos son del usuario y no tienen equivalente remoto, así que la sincronización del catálogo no puede modificarlos ni perderlos. Hay que decidir qué se guarda, qué se calcula, y cómo agregar las tablas nuevas sin borrar los favoritos ni el catálogo de quien ya tiene la app instalada.

***Decisión***

* Se definieron dos tablas en el archivo de los datos del usuario (user_data_tables.dart), junto a Favorites: TriviaResults, con una fila por partida (id autoincremental, score, correctAnswers, bestStreak y playedAt), y TriviaAnswers, con una fila por cada pregunta de la partida (id, triviaResultId que apunta a TriviaResults, pokemonId que apunta a Pokemons y correct).

* guardarPartida inserta la partida y todas sus respuestas en una sola transacción. Si algo falla, no queda una partida sin respuestas (RNF-RES-04).

* El ranking es un Stream de las mejores partidas. Ordena por puntaje descendente y, si empatan, gana la que se jugó primero (por fecha y luego por id, porque la fecha se guarda en segundos). La consulta tiene un límite de 10. La pantalla muestra las 3 mejores y un botón "Ver todas" que abre una hoja con las 10.

* Las estadísticas (partidas jugadas, mejor racha y máximo de aciertos) salen de una sola consulta con COUNT y MAX. Sin partidas, COUNT da 0 y MAX da null, por eso se usa ?? 0.

* Los logros no se guardan, se calculan a partir de las estadísticas (logrosDesbloqueados). Son cuatro, y sus umbrales viven en ReglasTrivia: Primeros pasos (jugar una partida), En racha (5 aciertos seguidos en una partida), Partida perfecta (acertar las 10) y Veterano (jugar 10 partidas). Al terminar una partida se muestran los logros recién desbloqueados.

* La versión del esquema de la base es 3. Cada migración es independiente (if desde menor que N), de modo que se llega a la versión 3 desde cualquiera anterior. La migración de la versión 3 crea TriviaResults y después TriviaAnswers, en ese orden por la clave foránea, y no toca las tablas existentes.

***Alternativas consideradas***

* Guardar los logros en una tabla. Se descartó porque se pueden recalcular, y guardarlos duplicaría el dato y podría dejarlo desincronizado de las partidas.

* Guardar los resultados en SharedPreferences. Se descartó porque no permite consultas ni orden, y no es reactivo, por lo que el ranking no se actualizaría solo.

* Guardar solo el puntaje de cada partida. Se descartó porque guardar también cada respuesta permite saber qué Pokémon se acertaron y fallaron en cada partida.

* Insertar la partida y las respuestas por separado. Se descartó porque una interrupción entre las dos escrituras dejaría una partida sin respuestas.

* Recrear la base al subir de versión. Se descartó porque borraría los favoritos y las partidas de quien ya usa la app.

***Consecuencias***

*Positivas*

* El ranking y las estadísticas se actualizan solos al guardar una partida.

* Los logros nunca quedan desincronizados de los datos.

* Los favoritos, el catálogo y las partidas se conservan al actualizar la app.

* La sincronización no modifica estas tablas.

*Negativas*

* Si cambia un umbral de un logro, también cambian los logros de las partidas ya jugadas, porque se recalculan.

* Se guarda una fila por cada pregunta, así que la tabla crece con cada partida.

* Cada cambio en las tablas obliga a subir schemaVersion, escribir una migración y volver a correr build_runner.

***ADR-017*** *Favoritos que funcionan sin conexión*

***Contexto***

Los favoritos son datos del usuario y no tienen equivalente remoto, así que deben poder marcarse, quitarse y verse sin conexión. Para que un favorito sirva sin conexión no basta con la fila que lo marca, porque su pantalla de detalle necesita el detalle guardado en la base y sus imágenes en la caché. Pero el detalle solo se descarga cuando alguien abre esa pantalla, y un favorito se puede marcar desde el catálogo sin haberla abierto nunca.

Además, marcar un favorito debe reflejarse de inmediato y no esperar a la red (RF-FAV-04), y el corazón de cada tarjeta debe actualizarse sin volver a cargar todo el catálogo.

***Decisión***

* Los favoritos están en la tabla Favorites, dentro del archivo de los datos del usuario (user_data_tables.dart), con el id del Pokémon y la fecha en que se marcó (createdAt). La sincronización del catálogo no la toca (ADR-001 y ADR-009).

* alternarFavorito marca el favorito si no lo era y lo quita si lo era. Leer y escribir van en una sola transacción, para que dos toques seguidos no se pisen. Solo escribe en la base local, nunca espera a la red.

* Hay dos Streams distintos sobre la misma tabla. observarIdsFavoritos devuelve solo el conjunto de ids, cada corazón mira si su id está ahí, con select, para redibujarse solo cuando cambia su propio favorito, así que marcar un favorito no vuelve a emitir la lista del catálogo. observarFavoritos devuelve los Pokémon completos para su pantalla, con un inner join con el catálogo y un left join con los tipos, del más reciente al más antiguo (por createdAt y luego por id, porque la fecha se guarda en segundos).

* Después de guardar, alternarFavorito llama a sincronizarDetallesFavoritos sin esperarla (unawaited). Así el favorito se guarda y se muestra al instante, y su detalle se descarga en segundo plano.

* sincronizarDetallesFavoritos descarga los detalles que faltan de uno en uno, para no cargar la API. Cada vuelta vuelve a consultar qué falta (favoritosSinDetalle, un left join entre Favorites y PokemonDetails que se queda con los que no tienen detalle), por lo que incluye los favoritos que se marquen mientras corre y termina solo cuando ya no queda ninguno. Si ya hay un recorrido en curso, se devuelve ese en lugar de empezar otro.

* Al terminar los detalles, se guardan en la caché el sprite y el artwork de cada favorito con getSingleFile, que solo descarga lo que falta. Las versiones shiny no se precargan para no gastar espacio, se guardan al verlas.

* Si un detalle falla, lo más probable es que no haya red, así que el recorrido se detiene y se registra en consola. sincronizacionFavoritosProvider lo vuelve a lanzar al crearse y cada vez que regresa la conexión, porque observa el contador conexionRecuperadaProvider. FavoritesScreen mantiene vivo ese provider, y existe desde que se abre la app porque MainScreen usa un IndexedStack.

* La pantalla sigue el mismo patrón que el resto, FavoritesScreen es la única que conoce Riverpod y FavoritesPage solo dibuja, con estados de carga, error con Reintentar y vacío con un mensaje que explica cómo agregar uno.

***Alternativas consideradas***

* Guardar el favorito como una columna en la tabla de Pokémon. Se descartó porque mezclaría un dato del usuario con el catálogo, que la sincronización reescribe (ADR-009).

* Guardar los favoritos en SharedPreferences. Se descartó porque no permite el join con el catálogo ni es reactivo, y la pantalla de favoritos no se actualizaría sola.

* Esperar a que el detalle se descargue antes de marcar el favorito. Se descartó porque sin conexión nunca terminaría, y con red lenta el corazón tardaría en responder (RF-FAV-04).

* Descargar solo el detalle cuando el usuario abre el favorito. Se descartó porque un favorito marcado desde el catálogo no tendría su detalle ni sus imágenes sin conexión.

* Descargar todos los detalles pendientes en paralelo. Se descartó porque podría gastar el límite de peticiones de la API, y de uno en uno el efecto para el usuario es el mismo, porque ocurre en segundo plano.

* Usar la lista de favoritos completos para saber qué corazones marcar. Se descartó porque cada cambio volvería a emitir toda la lista y a redibujar las tarjetas, cuando solo hace falta saber si un id está o no.

***Consecuencias***

*Positivas*

* Marcar o quitar un favorito se refleja de inmediato, con o sin conexión.

* Un favorito marcado sin conexión se completa solo cuando vuelve internet, sin que el usuario haga nada.

* Los favoritos se ven con su detalle y sus imágenes sin conexión.

* Dos toques seguidos no dejan la tabla en un estado inconsistente, y nunca corren dos descargas a la vez.

* La sincronización del catálogo no modifica los favoritos.

*Negativas*

* Un favorito marcado sin conexión no tiene su detalle ni sus imágenes hasta que vuelve la conexión y termina la descarga.

* Si un detalle falla, el recorrido se detiene y los demás favoritos y las imágenes esperan a la siguiente reconexión.

* Las imágenes de los favoritos comparten la caché, que se limita por cantidad (PS-08). Si expulsa alguna, se vuelve a guardar en el siguiente recorrido, al abrir la app o al volver la conexión.

* Las versiones shiny no se precargan, así que sin conexión solo se ven las que ya se hayan visto antes.
