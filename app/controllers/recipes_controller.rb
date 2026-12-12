class RecipesController < ApplicationController
  before_action :set_recipe, only: %i[show edit update destroy brew]

  def index
    @recipes = Recipe.includes(:pours).recently_used_first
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

  # タイマー開始時に呼ばれ、一覧の並び順に使う最終使用日時を記録する。
  def brew
    @recipe.update_column(:last_brewed_at, Time.current)

    head :no_content
  end

  private

  def set_recipe
    @recipe = Recipe.find(params[:id])
  end

  def recipe_params
    params.require(:recipe).permit(
      :name,
      :coffee_grams,
      :notes,
      pours_attributes: %i[id minutes seconds water_grams _destroy]
    )
  end
end
