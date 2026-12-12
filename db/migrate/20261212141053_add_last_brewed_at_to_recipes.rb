class AddLastBrewedAtToRecipes < ActiveRecord::Migration[8.1]
  def change
    add_column :recipes, :last_brewed_at, :datetime
    add_index :recipes, :last_brewed_at
  end
end
