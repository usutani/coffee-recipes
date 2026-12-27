require "test_helper"

class SeedsTest < ActiveSupport::TestCase
  test "keeps the existing pours when seeding a recipe fails" do
    recipe = recipes(:standard)
    original_pours = recipe.pours.map { |pour| [ pour.time_seconds, pour.water_grams ] }

    # 既存の投入を消した後、新しい投入の保存だけを失敗させる。
    # トリガーはテストのトランザクションとともに取り消される。
    Pour.connection.execute(<<~SQL)
      CREATE TRIGGER reject_pours BEFORE INSERT ON pours
      BEGIN SELECT RAISE(ABORT, 'rejected'); END
    SQL

    assert_raises(ActiveRecord::StatementInvalid) { Rails.application.load_seed }
    assert_equal original_pours, recipe.pours.reload.map { |pour| [ pour.time_seconds, pour.water_grams ] }
  end
end
