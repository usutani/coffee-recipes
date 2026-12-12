# Coffee Recipes

ハンドドリップコーヒーのレシピを管理する Rails アプリです。

- Ruby on Rails 8.1 / SQLite
- ERB + Hotwire（Turbo / Stimulus）+ importmap
- スタイルシートは BEM で記述
- 37signals の Campfire / Writebook / Fizzy のような、ビルド不要でシンプルな構成

要件は [docs/requirements.md](docs/requirements.md)、設計上の決定事項と保留事項は
[docs/decisions.md](docs/decisions.md) にまとめています。

## フェーズ1の実装範囲

- レシピの一覧表示・登録・編集・削除
- レシピ名、コーヒー粉の量、お湯の量、備考の管理
- お湯の量は最終投入の累計から自動計算
- 可変の投入回数（経過時間の「分・秒」と、その時点までの累計お湯量）
- PC / スマートフォン対応のレスポンシブ UI
- 日本語のバリデーションメッセージ

## フェーズ2の実装範囲

- レシピ詳細画面で、ドリップ中にレシピを確認できる
- 最終投入時刻を一周分とした円形タイマー
- 各投入時刻を示す区切り線と、投入スケジュールの表示
- 1つのボタンでタイマーの開始・リセット
- 最初の投入が0秒のレシピでは、開始前に3秒のカウントダウンを表示
- 最終投入時刻で停止し、投入タイミングを強調表示
- PC / スマートフォン対応

## セットアップ

```bash
bin/setup --skip-server
bin/rails db:seed   # サンプルレシピを登録する場合
bin/dev -b 0.0.0.0
```

同じネットワークの PC やスマートフォンからは `http://<開発PCのIPアドレス>:3000` で参照できます。
Omarchy の既定 UFW は incoming を全拒否しているため、初回のみ
`sudo ufw allow from <LANのサブネット> to any port 3000 proto tcp` が必要です。

## スマートフォンからの参照（Tailscale）

自宅 LAN の IP は DHCP で変わるため、Tailscale の固定 IP を使うと URL が安定します。
ホスト側で 3000 番を Tailscale インターフェースにだけ開放します（初回のみ。設定は再起動後も保持されます）。

```bash
sudo ufw allow in on tailscale0 to any port 3000 proto tcp
```

スマートフォンで Tailscale を接続し、`http://<Tailscale IP>:3000` を開きます。IP は
`tailscale ip -4` で確認できます（例: `http://100.x.y.z:3000`）。Safari の
「ホーム画面に追加」でアイコン化しておくと、IP の入力が要りません。

Tailscale IP はノードに固定され、DHCP のように変わりません。IP アドレスは開発環境では
自動的に許可されるため、`config.hosts` の追加は不要です。自宅では LAN 経由の直接接続に
なるので、速度も落ちません。

## テスト

```bash
bin/rails test
bin/rubocop
```

## 構成メモ

- `Recipe` が `Pour` を複数持つ。投入順は `time_seconds` で並ぶ。
- 投入行の追加・削除は `app/javascript/controllers/nested_form_controller.js` が担当する。
- 円形タイマーの開始・リセットと経過表示は `app/javascript/controllers/timer_controller.js` が担当する。
- 一覧の並び順は `Recipe.recently_used_first`。最終使用日時の降順で、未使用は作成日時を基準にする。
- タイマー開始時に `POST /recipes/:id/brew` で最終使用日時を記録し、カードに「3日前に使用」と表示する。
- 入力エラーはフォーム上部のサマリーと各項目の下に表示する。
- 認証は未実装（同一ネットワークまたは Tailscale の tailnet 内からの試用を想定）。

## ライセンス

MIT License。[LICENSE](LICENSE) を参照してください。
