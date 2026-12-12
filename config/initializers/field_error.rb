# エラー表示はフォーム上部のサマリーと各項目のメッセージで行うため、
# Rails が自動で付与する field_with_errors のラッパーは使わない。
Rails.application.config.action_view.field_error_proc = ->(html_tag, _instance) { html_tag }
