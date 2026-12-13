# ADR 0012 · «Hoy» como mazo de cartas: elegir la receta deslizando

**Estado:** aceptada

## Contexto
«Hoy» era una lista con secciones ([ADR 0011](0011-mostrar-todas-las-recetas.md)). Para «¿qué como hoy?», una lista larga obliga a comparar muchas recetas a la vez. El usuario quiere decidir como en las apps de citas: ver una receta, decir sí o no y pasar a la siguiente. [ADR 0008](0008-capa-de-presentacion.md) ya preveía un swipe sobre `RecipeRankingResult`, y `TodayViewModel` ya sabía descartar y elegir.

## Decisión
- **Una carta cada vez**, en el orden del ranking: lo que se puede cocinar ya sale primero. Las siguientes cartas asoman detrás, en blanco para que no se mezcle su texto, y un contador discreto («3 de 15») dice cuánto queda.
- **Izquierda = «Hoy no».** Solo descarta para hoy, en esta sesión. No se guarda en el historial ni toca la variedad, así que la receta vuelve otro día o al cambiar los filtros.
- **Derecha = «¡Esta!».** Registra la elección en el historial, que alimenta la variedad, y abre la receta. Lo eligió el usuario frente a la alternativa de guardarla en una lista corta.
- **Nunca solo con el gesto:** botones «Hoy no» (✕), «Deshacer» y «¡Esta!» (✓) siempre visibles. Para VoiceOver, la carta es un solo elemento con las acciones «Elegir», «Hoy no» y «Deshacer». Con «Reducir movimiento» no hay rotación ni animación de vuelo.
- **Respuesta háptica** al pasar el umbral del gesto.
- **La lista con secciones sigue ahí**, en un selector Cartas/Lista de la barra. La lista enseña todas las recetas, también las descartadas, y tocar una la elige igual que deslizarla.
- **Fin del mazo:** «Ya las has visto todas», con «Ver como lista» (botón principal) y «Empezar de nuevo».
- **La carta (`RecipeCard`)** se construye en Presentation a partir del resultado del ranking. Muestra, de arriba abajo:
  1. El nombre.
  2. El motivo principal que no repita los grupos de ingredientes (por ejemplo, «Gasta pronto» o «Nunca la has hecho»). «Faltan…», «Descongela…» y «Lo tienes todo» no salen en la carta porque los grupos ya lo dicen.
  3. «Esfuerzo n de 5 · Se puede congelar».
  4. Los ingredientes agrupados en «Tienes», «Descongela» y «Te falta».
  5. El resto de motivos en una línea.
- Para nombrar los ingredientes, `RecipeRankingResult` gana `ingredients: [ReasonIngredient]`, con valor por defecto.
- Sin fotos falsas: mientras no haya imágenes, la cabecera es un fondo suave con un símbolo.

## Alternativas
- *Guardar en una lista corta con el gesto a la derecha y elegir al final:* añade un paso. El usuario prefirió elegir directamente.
- *Corazón para elegir:* se confundiría con «favorito» cuando exista. Se usa ✓.
- *Quitar la lista:* sin ella no hay forma rápida de ver el panorama completo ni de volver a una receta descartada.

## Consecuencias
- Decidir qué cocinar es un gesto por receta.
- Lo descartado no se guarda: al cerrar la app, el mazo vuelve a empezar. Si molesta, se podrá recordar el descarte «hasta mañana».
- La pantalla de la receta enseña de momento los ingredientes y los motivos. Los pasos y las fotos llegarán con la pantalla de recetas. El nombre va dentro de la pantalla, no en la barra, para que uno largo ocupe dos líneas en vez de cortarse.
