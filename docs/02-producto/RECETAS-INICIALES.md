# Recetas de ejemplo

> **Estado:** decidido para la Fase 2. La app carga estas 15 recetas la primera vez que arranca, para que la pestaña «Hoy» tenga algo que proponer en cuanto hay comida en la despensa. Se pueden borrar o sustituir cuando exista la pantalla de recetas.

## Reglas

- Se cargan **una sola vez**, después del [catálogo inicial](CATALOGO-INICIAL.md), y solo si no hay ninguna receta. Quien ya tiene recetas propias no recibe los ejemplos.
- Solo usan ingredientes del catálogo inicial. Si el usuario ha borrado un ingrediente antes de la carga, la receta que lo usa no se carga.
- Tienen 3 o 4 ingredientes. No se cuentan sal, pimienta ni agua: se da por hecho que hay.
- Son variadas a propósito, para que se vean el ranking y sus motivos: todos los niveles de esfuerzo, ingredientes que caducan en 1 o 2 días, productos congelados y platos que se pueden congelar.
- «Hoy» las muestra todas, de cualquier esfuerzo y aunque falten ingredientes ([ADR 0011](../04-decisiones/0011-mostrar-todas-las-recetas.md)).

## Lista

| id | Receta | Ingredientes | Esfuerzo | Plato congelable |
| --- | --- | --- | --- | --- |
| `starter_avocado_toast` | Tostada de aguacate con huevo | Pan, aguacate, huevos | 1 | No |
| `starter_yogurt_bowl` | Yogur con fresas y avena | Yogur natural, fresas, copos de avena | 1 | No |
| `starter_caprese` | Ensalada caprese | Tomate, mozzarella, hierbas frescas, aceite de oliva | 1 | No |
| `starter_chickpea_tuna_salad` | Ensalada de garbanzos y atún | Garbanzos cocidos, atún en lata, tomate, pepino | 1 | No |
| `starter_chicken_wrap` | Wrap de pollo | Tortillas de trigo, pechuga de pollo, lechuga, tomate | 2 | No |
| `starter_carbonara` | Pasta carbonara | Pasta, bacon, huevos, queso curado | 2 | No |
| `starter_baked_salmon` | Salmón al horno con brócoli | Salmón, brócoli, limón | 2 | No |
| `starter_garlic_prawns` | Gambas al ajillo | Gambas, ajo, aceite de oliva, pan | 2 | No |
| `starter_fried_rice` | Arroz salteado con verduras y huevo | Arroz, verduras congeladas, huevos, jamón cocido | 2 | Sí |
| `starter_tofu_stir_fry` | Salteado de tofu con verduras | Tofu, pimiento, calabacín, arroz | 3 | Sí |
| `starter_zucchini_soup` | Crema de calabacín | Calabacín, patata, cebolla, nata para cocinar | 3 | Sí |
| `starter_fish_with_peas` | Pescado blanco con guisantes | Pescado blanco, guisantes congelados, ajo, caldo | 3 | No |
| `starter_lentil_stew` | Lentejas estofadas | Lentejas, zanahoria, patata, cebolla | 4 | Sí |
| `starter_meatballs` | Albóndigas en salsa de tomate | Carne picada, tomate triturado, cebolla, ajo | 4 | Sí |
| `starter_spinach_quiche` | Quiche de espinacas | Masa de hojaldre, espinacas, huevos, nata para cocinar | 5 | Sí |

## Cómo probarlo

1. Añade a la despensa (nevera) pan, aguacate, huevos, pasta, bacon y queso curado.
2. Vuelve a «Hoy»: arriba salen la tostada y la carbonara, con «Lo tienes todo». La tostada va primero si el aguacate caduca antes.
3. Debajo salen las otras 13, cada una con lo que le falta («Falta: …» o «Faltan N ingredientes»). Lo que está en el congelador no cuenta para «comer ahora».
