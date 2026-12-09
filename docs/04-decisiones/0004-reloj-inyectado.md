# ADR 0004 · El dominio recibe el reloj por parámetro

**Estado:** aceptada

## Contexto
La variedad y la ventana de historial dependen de la fecha actual. Con `Date.now` dentro del caso de uso, los tests dependen del día en que se ejecutan y no pueden fijar escenarios como «cocinada hace 5 días».

## Decisión
`RankRecipesUseCase` recibe `now: @Sendable () -> Date`, con `{ .now }` por defecto. El dominio no llama a `Date.now` en ningún cálculo.

## Alternativas
- *Protocolo `Clock` propio*: más formal, pero más código para el mismo resultado.
- *`Clock` de la librería estándar*: pensado para medir duraciones, no para fechas de calendario.

## Consecuencias
- Tests deterministas con una fecha fija.
- La app no cambia: usa el valor por defecto.
