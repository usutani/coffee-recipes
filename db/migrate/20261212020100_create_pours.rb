class CreatePours < ActiveRecord::Migration[8.1]
  def change
    create_table :pours do |t|
      t.references :recipe, null: false, foreign_key: true
      t.integer :time_seconds, null: false, default: 0
      t.decimal :water_grams, precision: 6, scale: 1, null: false

      t.timestamps
    end

    add_index :pours, [ :recipe_id, :time_seconds ]
  end
end
