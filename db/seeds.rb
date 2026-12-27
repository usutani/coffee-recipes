# レシピの原本。更新のたびに投入し、同じ名前のレシピを上書きする。
recipes = [
  {
    name: "基本の4:6レシピ",
    coffee_grams: 12,
    notes: "40gで蒸らし、30秒後から65gずつ注ぎます。",
    pours: [ [ 0, 40 ], [ 30, 105 ], [ 50, 170 ], [ 70, 235 ], [ 90, 300 ] ]
  },
  {
    name: "深煎りアイスコーヒー",
    coffee_grams: 15,
    notes: "氷100gの上に抽出して冷やします。",
    pours: [ [ 0, 30 ], [ 30, 90 ], [ 50, 150 ] ]
  },
  {
    name: "葛西甲乙さん",
    coffee_grams: 11.5,
    notes: "【2025年版】絶対失敗しない！ドリップコーヒーの正しい淹れ方を教えます。【永久保存版】 - YouTube\nhttps://www.youtube.com/watch?v=Rp38Cau-muI",
    pours: [ [ 0, 30 ], [ 30, 100 ], [ 60, 150 ], [ 90, 200 ] ]
  }
]

recipes.each do |attributes|
  # 保存に失敗したとき、削除した投入も元に戻す。
  Recipe.transaction do
    recipe = Recipe.find_or_initialize_by(name: attributes[:name])
    recipe.assign_attributes(attributes.slice(:coffee_grams, :notes))
    recipe.pours.destroy_all if recipe.persisted?
    attributes[:pours].each do |time_seconds, water_grams|
      recipe.pours.build(time_seconds: time_seconds, water_grams: water_grams)
    end
    recipe.save!
  end
end

puts "Seeded #{Recipe.count} recipes / #{Pour.count} pours."
