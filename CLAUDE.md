# CLAUDE.md

## プロジェクト概要

falco-sandbox は Falco OSS のローカル検証環境です。Lima + k3s 上で Falco を動作させます。

## kubectl / helm の操作

- `export KUBECONFIG=...` や `kubectl config use-context` で context を切り替えない
- 常に `--kubeconfig` オプションで明示的に指定する
- Lima + k3s の kubeconfig パス: `~/.lima/falco/copied-from-guest/kubeconfig.yaml`

```bash
KC="--kubeconfig ~/.lima/falco/copied-from-guest/kubeconfig.yaml"
kubectl $KC get pods -n falco
helm $KC upgrade falco falcosecurity/falco --namespace falco ...
```

## ディレクトリ構成

- `setup/` - sandbox の構築スクリプトと設定
- `docs/` - 利用方法・構成図・トラブルシューティング
- `experiments/` - 実験ごとにサブディレクトリを作成する
- `research/` - 調査レポートを単一ファイルで配置する
- `experiments/_template/` - 新しい実験を作成する際にコピーする

## 新しい実験の作成

```bash
cp -r experiments/_template experiments/<実験名>
```

## 新しい調査レポートの作成

`research/` に markdown ファイルを作成する。
