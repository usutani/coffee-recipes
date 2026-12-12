class Pour < ApplicationRecord
  belongs_to :recipe, inverse_of: :pours

  before_validation :compose_time_seconds

  validates :time_seconds, presence: true,
    numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 86_400 }
  validates :water_grams, presence: true,
    numericality: { greater_than: 0, less_than_or_equal_to: 10_000 }

  # 保存前でも、入力中の「分」「秒」を反映した経過時間を返す。
  # 親レコードのバリデーション時点では、まだ compose_time_seconds が
  # 走っていないため、最終投入の判定にはこちらを使う。
  def effective_time_seconds
    return time_seconds.to_i if @minutes.nil? && @seconds.nil?

    minutes.to_i * 60 + seconds.to_i
  end

  # 分・秒の入力欄から time_seconds を組み立てるための仮想属性。
  def minutes
    return @minutes unless @minutes.nil?
    return if new_record?

    time_seconds.to_i / 60
  end

  def minutes=(value)
    @minutes = value
  end

  def seconds
    return @seconds unless @seconds.nil?
    return if new_record?

    time_seconds.to_i % 60
  end

  def seconds=(value)
    @seconds = value
  end

  private

  def compose_time_seconds
    return if @minutes.nil? && @seconds.nil?

    self.time_seconds = minutes.to_i * 60 + seconds.to_i
  end
end
