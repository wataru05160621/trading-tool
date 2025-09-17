# Trading Tool

## Linting MQL Sources

Run the repository's MQL linterを使って、リファクタリング前にスタイル違反を洗い出せます。

```bash
scripts/lint_mql.py --quiet
```

`.cpplintrc` で `.mq4` / `.mq5` に合わせたルールを指定しています。未インストールの場合は以下で cpplint を導入してください。

```bash
python3 -m pip install --user cpplint
```

必要に応じて `--quiet` を外すなど、cpplint へ渡す追加引数も指定できます。スタイル違反があると非ゼロ終了するため、CI や pre-commit への組み込みにも対応できます。

## Formatting MQL Sources

Prettier をベースにしたシンプルな MQL フォーマッターを同梱しています。初回は npm で依存関係を導入してください。

```bash
npm install
```

保存前の一括整形やフォーマットチェックは以下の npm スクリプトから実行できます。

```bash
npm run format       # src/**/*.mq4, src/**/*.mq5 を整形
npm run format:check # 差分がないか確認
```

Prettier は `prettier.config.cjs` で同梱プラグイン（`prettier-plugins/mql`）を読み込み、`tabWidth: 4` / `printWidth: 120` などの既定値を適用します。

### エディタで保存時に整形する例（Visual Studio Code）

`.vscode/settings.json` を追加済みです。Prettier 拡張機能（`esbenp.prettier-vscode`）をインストールすると、`.mq4` / `.mq5` を保存したタイミングで自動整形されます。

```json
{
  "editor.formatOnSave": true,
  "[mq4]": {
    "editor.defaultFormatter": "esbenp.prettier-vscode"
  },
  "[mq5]": {
    "editor.defaultFormatter": "esbenp.prettier-vscode"
  },
  "prettier.requireConfig": true
}
```

Visual Studio Code 以外のエディタを使う場合も、保存時に Prettier を呼び出す設定があれば同様の挙動を実現できます。
