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
    if @recipe.stale_pours?(pour_rows)
      render_stale_edit
    elsif @recipe.update(recipe_params)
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

  # 削除済みの投入を含むまま保存すると404になり、入力が失われる。
  # 入力を残して編集画面に戻し、確認のうえ保存し直してもらう。
  def render_stale_edit
    @recipe.assign_attributes(recipe_params.except(:pours_attributes))
    @recipe.replace_pours_with(pour_rows)
    @recipe.errors.add(:base, "編集中に、ほかの操作でお湯の投入が変更されました。まだ保存されていません。表示中の内容でよければ、もう一度保存してください。")

    render :edit, status: :unprocessable_entity
  end

  # フォームからは行番号をキーにしたハッシュで届く。
  def pour_rows
    rows = recipe_params[:pours_attributes] || []
    rows = rows.values if rows.respond_to?(:values)
    rows.map(&:to_h)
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
