import Foundation

/// Ingredientes con los que arranca la app, para que añadir a la despensa sea de un toque desde el primer día.
/// La lista y sus reglas están en docs/02-producto/CATALOGO-INICIAL.md: si cambia una, cambia la otra.
public enum StarterCatalog {
    /// Categoría cuyos productos van al congelador en el camino rápido.
    public static let frozenCategory = "Congelados"

    public static let ingredients: [Ingredient] = [
        Ingredient(id: "tomato", name: "Tomate", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: false, defaultShelfLifeDays: 7),
        Ingredient(id: "lettuce", name: "Lechuga", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: false, defaultShelfLifeDays: 5),
        Ingredient(id: "spinach", name: "Espinacas", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 4),
        Ingredient(id: "onion", name: "Cebolla", category: "Frutas y verduras", expirationType: .durable, isFreezerFriendly: false, defaultShelfLifeDays: nil),
        Ingredient(id: "garlic", name: "Ajo", category: "Frutas y verduras", expirationType: .durable, isFreezerFriendly: false, defaultShelfLifeDays: nil),
        Ingredient(id: "potato", name: "Patata", category: "Frutas y verduras", expirationType: .durable, isFreezerFriendly: false, defaultShelfLifeDays: nil),
        Ingredient(id: "carrot", name: "Zanahoria", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 14),
        Ingredient(id: "zucchini", name: "Calabacín", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 6),
        Ingredient(id: "bell_pepper", name: "Pimiento", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 7),
        Ingredient(id: "broccoli", name: "Brócoli", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 5),
        Ingredient(id: "mushroom", name: "Champiñones", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 4),
        Ingredient(id: "cucumber", name: "Pepino", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: false, defaultShelfLifeDays: 6),
        Ingredient(id: "avocado", name: "Aguacate", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: false, defaultShelfLifeDays: 3),
        Ingredient(id: "lemon", name: "Limón", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 14),
        Ingredient(id: "banana", name: "Plátano", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 5),
        Ingredient(id: "apple", name: "Manzana", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: false, defaultShelfLifeDays: 21),
        Ingredient(id: "strawberry", name: "Fresas", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 3),
        Ingredient(id: "fresh_herbs", name: "Hierbas frescas", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 5),
        Ingredient(id: "milk", name: "Leche", category: "Lácteos", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 5),
        Ingredient(id: "plain_yogurt", name: "Yogur natural", category: "Lácteos", expirationType: .high, isFreezerFriendly: false, defaultShelfLifeDays: 10),
        Ingredient(id: "cream", name: "Nata para cocinar", category: "Lácteos", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 4),
        Ingredient(id: "butter", name: "Mantequilla", category: "Lácteos", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 30),
        Ingredient(id: "cheese_fresh", name: "Queso fresco", category: "Lácteos", expirationType: .high, isFreezerFriendly: false, defaultShelfLifeDays: 5),
        Ingredient(id: "cheese_cured", name: "Queso curado", category: "Lácteos", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 21),
        Ingredient(id: "mozzarella", name: "Mozzarella", category: "Lácteos", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 4),
        Ingredient(id: "eggs", name: "Huevos", category: "Lácteos", expirationType: .high, isFreezerFriendly: false, defaultShelfLifeDays: 21),
        Ingredient(id: "chicken_breast", name: "Pechuga de pollo", category: "Carne y pescado", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 2),
        Ingredient(id: "ground_beef", name: "Carne picada", category: "Carne y pescado", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 1),
        Ingredient(id: "pork_loin", name: "Lomo de cerdo", category: "Carne y pescado", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 3),
        Ingredient(id: "ham", name: "Jamón cocido", category: "Carne y pescado", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 4),
        Ingredient(id: "bacon", name: "Bacon", category: "Carne y pescado", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 7),
        Ingredient(id: "salmon", name: "Salmón", category: "Carne y pescado", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 2),
        Ingredient(id: "white_fish", name: "Pescado blanco", category: "Carne y pescado", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 1),
        Ingredient(id: "prawns", name: "Gambas", category: "Carne y pescado", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 1),
        Ingredient(id: "tofu", name: "Tofu", category: "Otros", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 5),
        Ingredient(id: "bread", name: "Pan", category: "Despensa", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 3),
        Ingredient(id: "pasta", name: "Pasta", category: "Despensa", expirationType: .durable, isFreezerFriendly: false, defaultShelfLifeDays: nil),
        Ingredient(id: "rice", name: "Arroz", category: "Despensa", expirationType: .durable, isFreezerFriendly: false, defaultShelfLifeDays: nil),
        Ingredient(id: "chickpeas", name: "Garbanzos cocidos", category: "Despensa", expirationType: .durable, isFreezerFriendly: false, defaultShelfLifeDays: nil),
        Ingredient(id: "lentils", name: "Lentejas", category: "Despensa", expirationType: .durable, isFreezerFriendly: false, defaultShelfLifeDays: nil),
        Ingredient(id: "canned_tuna", name: "Atún en lata", category: "Despensa", expirationType: .durable, isFreezerFriendly: false, defaultShelfLifeDays: nil),
        Ingredient(id: "crushed_tomato", name: "Tomate triturado", category: "Despensa", expirationType: .durable, isFreezerFriendly: false, defaultShelfLifeDays: nil),
        Ingredient(id: "flour", name: "Harina", category: "Despensa", expirationType: .durable, isFreezerFriendly: false, defaultShelfLifeDays: nil),
        Ingredient(id: "olive_oil", name: "Aceite de oliva", category: "Despensa", expirationType: .durable, isFreezerFriendly: false, defaultShelfLifeDays: nil),
        Ingredient(id: "tortillas", name: "Tortillas de trigo", category: "Despensa", expirationType: .durable, isFreezerFriendly: true, defaultShelfLifeDays: nil),
        Ingredient(id: "oats", name: "Copos de avena", category: "Despensa", expirationType: .durable, isFreezerFriendly: false, defaultShelfLifeDays: nil),
        Ingredient(id: "broth", name: "Caldo", category: "Despensa", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 4),
        Ingredient(id: "frozen_peas", name: "Guisantes congelados", category: "Congelados", expirationType: .durable, isFreezerFriendly: true, defaultShelfLifeDays: nil),
        Ingredient(id: "frozen_vegetables", name: "Verduras congeladas", category: "Congelados", expirationType: .durable, isFreezerFriendly: true, defaultShelfLifeDays: nil),
        Ingredient(id: "puff_pastry", name: "Masa de hojaldre", category: "Otros", expirationType: .high, isFreezerFriendly: true, defaultShelfLifeDays: 10)
    ]
}
