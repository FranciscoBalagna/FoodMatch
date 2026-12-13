import Foundation

/// Recetas de ejemplo con las que arranca la app, para que la pestaña «Hoy» tenga algo que proponer desde el primer día.
/// Solo usan ingredientes del catálogo inicial. La lista y sus reglas están en docs/02-producto/RECETAS-INICIALES.md:
/// si cambia una, cambia la otra.
public enum StarterRecipes {
    public static let recipes: [Recipe] = [
        // Esfuerzo 1: montar y listo.
        Recipe(id: "starter_avocado_toast", name: "Tostada de aguacate con huevo", ingredientIds: ["bread", "avocado", "eggs"],
               category: "Desayuno", lazinessLevel: 1, isFreezerFriendly: false),
        Recipe(id: "starter_yogurt_bowl", name: "Yogur con fresas y avena", ingredientIds: ["plain_yogurt", "strawberry", "oats"],
               category: "Desayuno", lazinessLevel: 1, isFreezerFriendly: false),
        Recipe(id: "starter_caprese", name: "Ensalada caprese", ingredientIds: ["tomato", "mozzarella", "fresh_herbs", "olive_oil"],
               category: "Ensalada", lazinessLevel: 1, isFreezerFriendly: false),
        Recipe(id: "starter_chickpea_tuna_salad", name: "Ensalada de garbanzos y atún",
               ingredientIds: ["chickpeas", "canned_tuna", "tomato", "cucumber"],
               category: "Ensalada", lazinessLevel: 1, isFreezerFriendly: false),
        // Esfuerzo 2: una sartén o el horno, poco más.
        Recipe(id: "starter_chicken_wrap", name: "Wrap de pollo", ingredientIds: ["tortillas", "chicken_breast", "lettuce", "tomato"],
               category: "Rápido", lazinessLevel: 2, isFreezerFriendly: false),
        Recipe(id: "starter_carbonara", name: "Pasta carbonara", ingredientIds: ["pasta", "bacon", "eggs", "cheese_cured"],
               category: "Pasta", lazinessLevel: 2, isFreezerFriendly: false),
        Recipe(id: "starter_baked_salmon", name: "Salmón al horno con brócoli", ingredientIds: ["salmon", "broccoli", "lemon"],
               category: "Pescado", lazinessLevel: 2, isFreezerFriendly: false),
        Recipe(id: "starter_garlic_prawns", name: "Gambas al ajillo", ingredientIds: ["prawns", "garlic", "olive_oil", "bread"],
               category: "Pescado", lazinessLevel: 2, isFreezerFriendly: false),
        Recipe(id: "starter_fried_rice", name: "Arroz salteado con verduras y huevo",
               ingredientIds: ["rice", "frozen_vegetables", "eggs", "ham"],
               category: "Arroz", lazinessLevel: 2, isFreezerFriendly: true),
        // Esfuerzo 3: cocinar de verdad, sin complicarse.
        Recipe(id: "starter_tofu_stir_fry", name: "Salteado de tofu con verduras",
               ingredientIds: ["tofu", "bell_pepper", "zucchini", "rice"],
               category: "Verdura", lazinessLevel: 3, isFreezerFriendly: true),
        Recipe(id: "starter_zucchini_soup", name: "Crema de calabacín", ingredientIds: ["zucchini", "potato", "onion", "cream"],
               category: "Cuchara", lazinessLevel: 3, isFreezerFriendly: true),
        Recipe(id: "starter_fish_with_peas", name: "Pescado blanco con guisantes",
               ingredientIds: ["white_fish", "frozen_peas", "garlic", "broth"],
               category: "Pescado", lazinessLevel: 3, isFreezerFriendly: false),
        // Esfuerzo 4 y 5: para cuando hay ganas (o para cocinar en lote y congelar).
        Recipe(id: "starter_lentil_stew", name: "Lentejas estofadas", ingredientIds: ["lentils", "carrot", "potato", "onion"],
               category: "Cuchara", lazinessLevel: 4, isFreezerFriendly: true),
        Recipe(id: "starter_meatballs", name: "Albóndigas en salsa de tomate",
               ingredientIds: ["ground_beef", "crushed_tomato", "onion", "garlic"],
               category: "Carne", lazinessLevel: 4, isFreezerFriendly: true),
        Recipe(id: "starter_spinach_quiche", name: "Quiche de espinacas", ingredientIds: ["puff_pastry", "spinach", "eggs", "cream"],
               category: "Horno", lazinessLevel: 5, isFreezerFriendly: true)
    ]
}
