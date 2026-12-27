class Pour < ApplicationRecord
  belongs_to :recipe, inverse_of: :pours

  validates :time_seconds, presence: true,
    numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 86_400 }
  validates :water_grams, presence: true,
    numericality: { greater_than: 0, less_than_or_equal_to: 10_000 }

  # 最終投入の判定に使う経過時間。未設定なら0秒とみなす。
  def effective_time_seconds
    time_seconds.to_i
  end

  # 分・秒の入力欄から time_seconds を組み立てるための仮想属性。
  # 仮想属性だけの変更は Rails に変更とみなされず、親から保存されない。
  # そのため、代入した時点で time_seconds に反映する。
  def minutes
    return @minutes unless @minutes.nil?
    return if new_record?

    time_seconds.to_i / 60
  end

  def minutes=(value)
    @minutes = value
    compose_time_seconds
  end

  def seconds
    return @seconds unless @seconds.nil?
    return if new_record?

    time_seconds.to_i % 60
  end

  def seconds=(value)
    @seconds = value
    compose_time_seconds
  end

  private

  def compose_time_seconds
    return if @minutes.nil? && @seconds.nil?

    self.time_seconds = minutes.to_i * 60 + seconds.to_i
  end
end
