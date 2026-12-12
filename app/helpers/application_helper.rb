module ApplicationHelper
  def pour_time(seconds)
    total = seconds.to_i
    return "0秒" if total.zero?

    minutes, seconds = total.divmod(60)
    parts = []
    parts << "#{minutes}分" if minutes.positive?
    parts << "#{seconds}秒" if seconds.positive?
    parts.join
  end

  def grams(value)
    "#{number_with_precision(value, precision: 1, strip_insignificant_zeros: true)}g"
  end

  # タイマー表示用の時計形式（例: 1:30）。
  def timer_clock(seconds)
    total = [ seconds.to_i, 0 ].max
    minutes, remainder = total.divmod(60)
    format("%d:%02d", minutes, remainder)
  end

  def coffee_ratio(recipe)
    return "—" unless recipe.ratio

    ratio = number_with_precision(recipe.ratio, precision: 1, strip_insignificant_zeros: true)
    "1 : #{ratio}"
  end

  # 一覧カード用。未使用のレシピはその旨を返す。
  def last_brewed_label(recipe)
    return "未使用" if recipe.last_brewed_at.blank?
    return "たった今使用" if recipe.last_brewed_at > 1.minute.ago

    "#{time_ago_in_words(recipe.last_brewed_at)}前に使用"
  end
end
