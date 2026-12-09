# ADR 0005 · Swift Testing y CI en macOS y Linux

**Estado:** aceptada

## Contexto
El motor de ranking no tenía tests y estaban previstos para el final del roadmap. Es la pieza que más cambia y la que más interesa demostrar.

## Decisión
- Tests con **Swift Testing** (`@Test`, `#expect`, tests parametrizados) desde ya, antes de la UI.
- Repositorios en memoria en lugar de mocks generados.
- GitHub Actions en cada PR: compila Domain y Data en macOS y ejecuta los tests en macOS y en Linux.

## Alternativas
- *XCTest*: válido, pero más verboso y sin parametrización nativa.
- *Solo macOS en CI*: no detectaría que el dominio empiece a depender de SwiftData.

## Consecuencias
- El job de Linux es la prueba automática de que el dominio es Swift puro.
- Los repositorios SwiftData necesitan tests de integración aparte, en macOS.
