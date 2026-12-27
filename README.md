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
bin/rails db:seed   # db/seeds.rb のレシピを登録する場合
bin/dev
```

ローカルの PC からは `http://localhost:3000` で参照できます。
同じ LAN の PC やスマートフォンから参照する場合は、`bin/dev -b 0.0.0.0` で起動します。
Omarchy の既定 UFW は incoming を全拒否しているため、初回のみ
`sudo ufw allow from <LANのサブネット> to any port 3000 proto tcp` が必要です。

## スマートフォンからの参照（Tailscale）

`bin/dev --tailscale` を使うと、tailnet 内に HTTPS で公開できます。自宅 LAN の IP は
DHCP で変わるため、スマートフォンからの常用の入口にはこちらを使います。

初回のみ、Tailscale 管理コンソールで Serve と HTTPS Certificates を有効化します。
`bin/dev --tailscale` の初回実行時に Serve が無効だと有効化用の URL が表示されるので、
その URL から有効化してもかまいません。Linux では次のコマンドで `tailscale` の操作権限を
付与します。

```bash
sudo tailscale set --operator=$USER
```

起動:

```bash
bin/dev --tailscale
```

`https://<マシン名>.<tailnet>.ts.net:43000/` が表示されます（例:
`https://omarchy.tail26c828.ts.net:43000/`）。スマートフォンで Tailscale を接続して開き、
Safari の「ホーム画面に追加」でアイコン化しておくと便利です。ポートを変える場合は
`PORT=4000 bin/dev --tailscale` のように指定します（URL は 44000 番になります）。

`tailscale serve` が tailnet からの HTTPS を `localhost:3000` に転送するため、UFW の 3000 番開放は不要です。
サーバーを停止すると公開設定も自動で解除されます。強制終了した場合は次で解除できます。

```bash
tailscale serve --https=43000 off
```

LAN から直接 `http://<開発PCのIPアドレス>:3000` で参照したい場合は、従来どおり
`bin/dev -b 0.0.0.0` で起動し、初回のみ
`sudo ufw allow from <LANのサブネット> to any port 3000 proto tcp` を実行します。

## 運用環境（本番モード）

開発中のコードやデータが普段使いに影響しないよう、運用環境は別の worktree を
本番モードで常駐させています。更新、tailnet への公開、バックアップは
[genkan](https://github.com/usutani/genkan) で行います。

- worktree: `~/Work/coffee-recipes-live`（`git worktree add --detach ~/Work/coffee-recipes-live master`）
- DB: `~/.local/share/coffee-recipes/production.sqlite3`（`DATABASE_PATH` で指定。worktree を作り直しても残る）
- サービス: systemd のユーザーサービス `coffee-recipes`（ログイン時に起動）
- URL: `https://<マシン名>.<tailnet>.ts.net:43001/`（ポート 3001 を genkan が公開）

`~/.config/systemd/user/coffee-recipes.service`:

```ini
[Unit]
Description=Coffee Recipes (daily use, production mode, served on the tailnet)
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
WorkingDirectory=%h/Work/coffee-recipes-live
Environment=RAILS_ENV=production
Environment=PORT=3001
Environment=DATABASE_PATH=%h/.local/share/coffee-recipes/production.sqlite3
ExecStart=/usr/bin/mise exec -- bin/dev -b 127.0.0.1
Restart=on-failure
SuccessExitStatus=143
RestartSec=10

[Install]
WantedBy=default.target
```

本番モードの Puma は既定で `0.0.0.0` で待ち受けるため、`-b 127.0.0.1` で tailnet 経由のみに絞っています。
worktree には `config/master.key` をコピーしておきます。

master にコミットした変更を運用環境に反映するには、genkan の「管理」で Coffee Recipes の「更新」を押します。
DB のバックアップ（`~/.local/share/coffee-recipes/backups/`）、master への切り替え、アセットのビルド、
マイグレーション、シードの投入、サービスの再起動と起動確認までを行います。
シードを投入するために、genkan の「設定」で「更新のたびにシードを投入する」を選んでおきます。

状態とログは `systemctl --user status coffee-recipes`、`journalctl --user -u coffee-recipes -f` で確認します（genkan の「ログ」でも見られます）。

## レシピの原本

レシピの原本は `db/seeds.rb` です。DB の内容はその写しで、運用 DB は
更新のたびにシードの内容で上書きされます。

- レシピは開発サーバーで登録・編集し、`db/seeds.rb` に反映してコミットします。
- 同じ名前のレシピは、普段使いの画面で直した内容も上書きされます（最終使用日時は残ります）。
- シードから消したレシピや、名前を変えたレシピの旧名は、運用 DB に残ります。必要なら手動で削除します。

## テスト

```bash
bin/rails test
bin/rails test:system   # Chrome または Chromium が必要
bin/rubocop
```

## 構成メモ

- `Recipe` が `Pour` を複数持つ。投入順は `time_seconds` で並ぶ。
- 投入行の追加・削除は `app/javascript/controllers/nested_form_controller.js` が担当する。
- 円形タイマーの開始・リセットと経過表示は `app/javascript/controllers/timer_controller.js` が担当する。
- 一覧の並び順は `Recipe.recently_used_first`。最終使用日時の降順で、未使用は作成日時を基準にする。
- タイマー開始時に `POST /recipes/:id/brew` で最終使用日時を記録し、カードに「3日前に使用」と表示する。
- 入力エラーはフォーム上部のサマリーと各項目の下に表示する。
- `bin/dev --tailscale` は `tailscale serve` で `https://<MagicDNS名>:43000` を公開する。
  Tailscale serve は Host ヘッダーを保持するため、取得した MagicDNS 名を
  `RAILS_DEVELOPMENT_HOSTS` に設定して Rails の HostAuthorization を通す。
- 認証は未実装（同一ネットワークまたは Tailscale の tailnet 内からの試用を想定）。
  Tailscale 経由のアクセス制御は tailnet の ACL に依存する。

## ライセンス

MIT License。[LICENSE](LICENSE) を参照してください。
