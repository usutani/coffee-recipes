recipes = [
  {
    name: "基本の4:6レシピ",
    coffee_grams: 12,
    water_grams: 300,
    notes: "40gで蒸らし、30秒後から65gずつ注ぎます。",
    pours: [ [ 0, 40 ], [ 30, 105 ], [ 50, 170 ], [ 70, 235 ], [ 90, 300 ] ]
  },
  {
    name: "深煎りアイスコーヒー",
    coffee_grams: 15,
    water_grams: 150,
    notes: "氷100gの上に抽出して冷やします。",
    pours: [ [ 0, 30 ], [ 30, 90 ], [ 50, 150 ] ]
  }
]

recipes.each do |attributes|
  recipe = Recipe.find_or_initialize_by(name: attributes[:name])
  recipe.assign_attributes(attributes.slice(:coffee_grams, :water_grams, :notes))
  recipe.pours.destroy_all if recipe.persisted?
  attributes[:pours].each do |time_seconds, water_grams|
    recipe.pours.build(time_seconds: time_seconds, water_grams: water_grams)
  end
  recipe.save!
end

puts "Seeded #{Recipe.count} recipes / #{Pour.count} pours."
