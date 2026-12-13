# ADR 0013 · Idioma del proyecto: código en inglés, documentación en español

**Estado:** aceptada

## Contexto
El proyecto mezcla dos idiomas sin una regla escrita. Las docs y los textos de la app están en español. El código y los commits están en inglés. Los comentarios van en español en Domain y Data, y en inglés en Presentation y en la app. Una auditoría pidió decidirlo y dejarlo por escrito.

## Decisión

| Qué | Idioma |
| --- | --- |
| Nombres en el código (tipos, funciones, variables, ids como `starter_carbonara`) | Inglés |
| Comentarios y documentación en el código (`//`, `///`) | Inglés |
| Mensajes de commit, nombres de rama, títulos y descripciones de PR | Inglés |
| Nombres de los tests (`@Test("…")`) | Inglés |
| Textos que ve el usuario en la app | Español |
| Documentación en `docs/` y ADRs | Español |

- Los commits siguen [Conventional Commits](https://www.conventionalcommits.org/) (`feat(today): …`, `fix(catalog): …`).
- Las ramas usan prefijos neutros: `feature/`, `fix/`, `refactor/`, `docs/`, `chore/`, `test/`.
- Los comentarios que hoy están en español en Domain y Data **no se traducen de golpe**: se pasan al inglés cuando se toca ese fichero. Así no hay un PR enorme que solo cambia comentarios.
- Los términos del dominio se escriben igual en todas partes: en las docs en español se nombra el tipo en inglés entre comillas de código (por ejemplo, `PantryItem`) la primera vez que aparece.

## Alternativas
- *Todo en español, código incluido:* más cómodo para escribirlo, pero un portfolio lo lee gente de cualquier país, y las APIs de Apple están en inglés: el código acabaría mezclando idiomas en cada línea.
- *Todo en inglés, docs incluidas:* consistente, pero las docs explican decisiones de producto pensadas para usuarios de habla hispana, y escribirlas en otro idioma las haría más pobres.
- *Traducir ya todos los comentarios:* deja el código uniforme hoy, pero es un cambio grande sin valor funcional y complica revisar el historial.

## Consecuencias
- Cualquier persona que lea el código lo entiende sin saber español; cualquier persona que lea las docs entiende el producto en el idioma de sus usuarios.
- Durante un tiempo convivirán comentarios en español en Domain y Data. Es una deuda conocida y se paga poco a poco.
- Las revisiones de código pueden señalar un comentario nuevo en español como un fallo de estilo.
