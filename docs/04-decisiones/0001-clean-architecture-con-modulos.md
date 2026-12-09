# ADR 0001 · Clean Architecture con Domain y Data como módulos de un paquete Swift local

**Estado:** aceptada

## Contexto
El motor de ranking es la parte más valiosa de la app y debe poder probarse sin UI ni base de datos. Con todas las carpetas dentro del mismo target de Xcode, la regla «el dominio no importa SwiftData» depende solo de la disciplina: nada impide romperla.

## Decisión
- Un paquete Swift local, `FoodMatchCore`, con dos módulos: `FoodMatchDomain` (solo `Foundation`) y `FoodMatchData` (depende de Domain y de SwiftData).
- El target de la app depende de ambos y actúa como composition root.
- `FoodMatchData` solo expone `FoodMatchPersistence` y `SwiftDataRepositories`; los modelos `@Model` y los repositorios concretos son internos.

## Alternativas
- *Un único target con carpetas*: más simple, pero las fronteras no se pueden verificar.
- *Un paquete por capa*: más aislamiento, pero demasiada ceremonia para el tamaño actual.
- *Frameworks de Xcode*: mismo efecto que el paquete, con más configuración en el `.xcodeproj` y peor para CI.

## Consecuencias
- Una dependencia en sentido contrario no compila.
- Los tests del dominio corren con `swift test`, sin simulador y también en Linux.
- Hay que marcar como `public` la API del dominio; es una lista explícita de lo que la app puede usar.
