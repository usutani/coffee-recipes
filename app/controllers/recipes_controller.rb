class RecipesController < ApplicationController
  before_action :set_recipe, only: %i[edit update destroy]

  def index
    @recipes = Recipe.includes(:pours).order(created_at: :desc)
  end

  def new
    @recipe = Recipe.new
    @recipe.pours.build
  end

  def create
    @recipe = Recipe.new(recipe_params)

    if @recipe.save
      redirect_to recipes_path, notice: "レシピを登録しました。"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @recipe.pours.build if @recipe.pours.empty?
  end

  def update
    if @recipe.update(recipe_params)
      redirect_to recipes_path, notice: "レシピを更新しました。"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @recipe.destroy
    redirect_to recipes_path, notice: "レシピを削除しました。"
  end

  private

  def set_recipe
    @recipe = Recipe.find(params[:id])
  end

  def recipe_params
    params.require(:recipe).permit(
      :name,
      :coffee_grams,
      :water_grams,
      :notes,
      pours_attributes: %i[id minutes seconds water_grams _destroy]
    )
  end
end
