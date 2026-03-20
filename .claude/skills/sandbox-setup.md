---
description: falco-sandbox 環境の自動構築。Lima + k3s + Falco をセットアップする
---

# sandbox-setup

falco-sandbox 環境を構築します。

## 手順

1. 前提条件を確認する (lima, helm, kubectl がインストール済みか)
2. `make setup` を実行する
3. Pod が Ready になるまで待つ
4. 動作テストを実行する

## コマンド

```bash
cd ~/wkdir/falco-sandbox
make setup
```

## 動作テスト

```bash
KC="--kubeconfig ~/.lima/falco/copied-from-guest/kubeconfig.yaml"
kubectl $KC run test-shadow --image=busybox --restart=Never -- sh -c "cat /etc/shadow; sleep 5"
kubectl $KC logs -n falco -l app.kubernetes.io/name=falco -c falco --tail=5
kubectl $KC delete pod test-shadow
```

`Warning Sensitive file opened for reading by non-trusted program` が表示されれば成功です。

## トラブルシューティング

問題が発生した場合は `docs/troubleshooting.md` を参照してください。
