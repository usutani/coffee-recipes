# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_12_141053) do
  create_table "pours", force: :cascade do |t|
    t.integer "recipe_id", null: false
    t.integer "time_seconds", default: 0, null: false
    t.decimal "water_grams", precision: 6, scale: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["recipe_id", "time_seconds"], name: "index_pours_on_recipe_id_and_time_seconds"
    t.index ["recipe_id"], name: "index_pours_on_recipe_id"
  end

  create_table "recipes", force: :cascade do |t|
    t.string "name", null: false
    t.decimal "coffee_grams", precision: 6, scale: 1, null: false
    t.decimal "water_grams", precision: 6, scale: 1, null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "last_brewed_at"
    t.index ["last_brewed_at"], name: "index_recipes_on_last_brewed_at"
  end

  add_foreign_key "pours", "recipes"
end
