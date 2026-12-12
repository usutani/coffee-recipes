class CreateRecipes < ActiveRecord::Migration[8.1]
  def change
    create_table :recipes do |t|
      t.string :name, null: false
      t.decimal :coffee_grams, precision: 6, scale: 1, null: false
      t.decimal :water_grams, precision: 6, scale: 1, null: false
      t.text :notes

      t.timestamps
    end
  end
end
