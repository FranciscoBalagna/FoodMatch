# ADR 0007 · Desempate del ranking por coincidencia y nombre

**Estado:** aceptada

## Contexto
Dos recetas pueden obtener exactamente el mismo score (por ejemplo, dos platos de ingredientes duraderos que nunca se han cocinado). `sorted` no es estable, así que el orden de esas recetas podía cambiar entre ejecuciones: la lista «salta» en la interfaz y no se puede testear.

## Decisión
`RankRecipesUseCase` ordena con un criterio total:
1. Score, de mayor a menor.
2. Porcentaje de coincidencia con la despensa, de mayor a menor.
3. Nombre, alfabético sin distinguir mayúsculas ni tildes.
4. Id, como último recurso para que el orden sea siempre total.

## Alternativas
- *Solo por nombre:* igual de determinista, pero no aporta nada al usuario.
- *Dejar el orden sin definir:* más simple, pero el resultado no es reproducible.

## Consecuencias
- El orden es reproducible en tests y estable en la interfaz.
- El segundo criterio refuerza la promesa del producto: ante la duda, lo que ya tienes en casa.
- La comparación de scores es exacta: dos recetas solo empatan si sus señales coinciden. Si en el futuro aparecen diferencias mínimas de coma flotante, se redondeará el score antes de ordenar.
