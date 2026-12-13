# 設計メモ

最終更新: 2026-12-13

## 決定事項

- 投入量は、各投の時点までの累計として扱う。
- 時間入力は「分」「秒」の2欄とする。
- お湯の総量は入力せず、最終投入の累計から自動計算する。
- フェーズ2は、レシピ詳細画面に円形タイマーを置く。
- 円形タイマーは最終投入時刻で停止する。
- 開始とリセットは1つのボタンで切り替える。
- 各投入時刻には、タイマー内の区切り線と投入スケジュールを表示する。
- 音や振動による通知は、初期実装では行わない。
- すべての投入が0秒のレシピでは、タイマーを開始せず、その旨を表示する。
- 最初の投入が0秒のレシピでは、開始ボタンを押してから3秒のカウントダウンを挿み、その終了を0:00とする。
- カウントダウン中は中央に残り秒数を表示し、音や振動は用いない。
- レシピ一覧は「最近使った順」とする。`last_brewed_at` の降順で並べ、未使用のレシピは
  作成日時を基準にするため、追加したばかりのレシピが末尾に埋もれない。
- 「使った」の記録はタイマー開始時（カウントダウン終了時）に行い、
  `POST /recipes/:id/brew` で `last_brewed_at` を更新する。
- 試用時の参照方法は `bin/dev --tailscale` による Tailscale の HTTPS URL
  （`https://<マシン名>.<tailnet>.ts.net:43000`）とする。`tailscale serve` が
  `localhost:3000` に転送するため、UFW の開放は不要。
- Tailscale Serve と HTTPS 証明書は tailnet で有効化する。Linux では初回のみ
  `sudo tailscale set --operator=$USER` を実行する。
- `tailscale serve` のポートは `4<PORT>`（既定 3000 → 43000）とする。443 番は
  ローカルの他プロセスと衝突するため使わない。
- `tailscale serve` は Host ヘッダーを保持するため、`bin/dev --tailscale` は取得した
  MagicDNS 名を `RAILS_DEVELOPMENT_HOSTS` に設定し、Rails の HostAuthorization を通す。
- LAN の IP は DHCP で変わるため常用の入口にはしない。LAN から直接参照する場合のみ
  `bin/dev -b 0.0.0.0` と UFW の 3000 番開放を使う。Omarchy の既定設定では incoming が
  全拒否で、LocalSend 用の 53317 だけが開いている。

## 保留事項

### 認証

- 現状: 未実装。同一ネットワークまたは Tailscale の tailnet 内からの試用を想定している。
  `bin/dev --tailscale` で公開する場合も、アクセス制御は tailnet の ACL に依存する。
- 候補: なし / Basic 認証 / ログイン機能。
- 判断材料: 試用の間だけ必要か、ONCE での公開後も必要か。
