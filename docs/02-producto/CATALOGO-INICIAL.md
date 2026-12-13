# Catálogo inicial de ingredientes

> **Estado:** decidido para la Fase 2. La app carga estos ingredientes la primera vez que arranca, para que añadir a la despensa sea de un toque desde el primer día ([FLUJO-DESPENSA.md](FLUJO-DESPENSA.md)).

## Reglas

- Se cargan **una sola vez**, en el primer arranque con el catálogo vacío. Si el usuario borra o edita uno, no vuelve a aparecer.
- El `id` es estable y en inglés (`snake_case`): las [recetas de ejemplo](RECETAS-INICIALES.md) lo usan como referencia.
- **Vida típica** = días que dura en nevera desde la compra, ya abierto o fresco. Es una estimación prudente que el usuario corrige con un toque; ante la duda, se elige el valor más corto, porque avisar un día antes no hace daño y avisar tarde sí.
- Los duraderos no tienen vida típica: quedan «Sin fecha» salvo que el usuario la ponga.
- Categorías: las mismas del formulario de crear ingrediente.

## Lista

| id | Nombre | Categoría | Tipo | Congelable | Vida típica (días) |
| --- | --- | --- | --- | --- | --- |
| `tomato` | Tomate | Frutas y verduras | Fresco | No | 7 |
| `lettuce` | Lechuga | Frutas y verduras | Fresco | No | 5 |
| `spinach` | Espinacas | Frutas y verduras | Fresco | Sí | 4 |
| `onion` | Cebolla | Frutas y verduras | Duradero | No | |
| `garlic` | Ajo | Frutas y verduras | Duradero | No | |
| `potato` | Patata | Frutas y verduras | Duradero | No | |
| `carrot` | Zanahoria | Frutas y verduras | Fresco | Sí | 14 |
| `zucchini` | Calabacín | Frutas y verduras | Fresco | Sí | 6 |
| `bell_pepper` | Pimiento | Frutas y verduras | Fresco | Sí | 7 |
| `broccoli` | Brócoli | Frutas y verduras | Fresco | Sí | 5 |
| `mushroom` | Champiñones | Frutas y verduras | Fresco | Sí | 4 |
| `cucumber` | Pepino | Frutas y verduras | Fresco | No | 6 |
| `avocado` | Aguacate | Frutas y verduras | Fresco | No | 3 |
| `lemon` | Limón | Frutas y verduras | Fresco | Sí | 14 |
| `banana` | Plátano | Frutas y verduras | Fresco | Sí | 5 |
| `apple` | Manzana | Frutas y verduras | Fresco | No | 21 |
| `strawberry` | Fresas | Frutas y verduras | Fresco | Sí | 3 |
| `fresh_herbs` | Hierbas frescas | Frutas y verduras | Fresco | Sí | 5 |
| `milk` | Leche | Lácteos | Fresco | Sí | 5 |
| `plain_yogurt` | Yogur natural | Lácteos | Fresco | No | 10 |
| `cream` | Nata para cocinar | Lácteos | Fresco | Sí | 4 |
| `butter` | Mantequilla | Lácteos | Fresco | Sí | 30 |
| `cheese_fresh` | Queso fresco | Lácteos | Fresco | No | 5 |
| `cheese_cured` | Queso curado | Lácteos | Fresco | Sí | 21 |
| `mozzarella` | Mozzarella | Lácteos | Fresco | Sí | 4 |
| `eggs` | Huevos | Lácteos | Fresco | No | 21 |
| `chicken_breast` | Pechuga de pollo | Carne y pescado | Fresco | Sí | 2 |
| `ground_beef` | Carne picada | Carne y pescado | Fresco | Sí | 1 |
| `pork_loin` | Lomo de cerdo | Carne y pescado | Fresco | Sí | 3 |
| `ham` | Jamón cocido | Carne y pescado | Fresco | Sí | 4 |
| `bacon` | Bacon | Carne y pescado | Fresco | Sí | 7 |
| `salmon` | Salmón | Carne y pescado | Fresco | Sí | 2 |
| `white_fish` | Pescado blanco | Carne y pescado | Fresco | Sí | 1 |
| `prawns` | Gambas | Carne y pescado | Fresco | Sí | 1 |
| `tofu` | Tofu | Otros | Fresco | Sí | 5 |
| `bread` | Pan | Despensa | Fresco | Sí | 3 |
| `pasta` | Pasta | Despensa | Duradero | No | |
| `rice` | Arroz | Despensa | Duradero | No | |
| `chickpeas` | Garbanzos cocidos | Despensa | Duradero | No | |
| `lentils` | Lentejas | Despensa | Duradero | No | |
| `canned_tuna` | Atún en lata | Despensa | Duradero | No | |
| `crushed_tomato` | Tomate triturado | Despensa | Duradero | No | |
| `flour` | Harina | Despensa | Duradero | No | |
| `olive_oil` | Aceite de oliva | Despensa | Duradero | No | |
| `tortillas` | Tortillas de trigo | Despensa | Duradero | Sí | |
| `oats` | Copos de avena | Despensa | Duradero | No | |
| `broth` | Caldo | Despensa | Fresco | Sí | 4 |
| `frozen_peas` | Guisantes congelados | Congelados | Duradero | Sí | |
| `frozen_vegetables` | Verduras congeladas | Congelados | Duradero | Sí | |
| `puff_pastry` | Masa de hojaldre | Otros | Fresco | Sí | 10 |

50 ingredientes: 18 de frutas y verduras, 8 lácteos y huevos, 8 de carne y pescado, 12 de despensa, 2 congelados y 2 en «Otros».

## Notas para la implementación

- «Tipo» se traduce a `ExpirationType` (`Fresco` → `.high`, `Duradero` → `.durable`) y «Congelable» a `isFreezerFriendly`.
- Los productos de «Congelados» se añaden por defecto al congelador cuando se usa el camino rápido.
- El caldo y la nata se cuentan ya abiertos: un brik cerrado dura mucho más, pero el riesgo de tirarlo empieza al abrirlo.
