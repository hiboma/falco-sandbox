# sandbox の利用方法

## 基本操作

全てのコマンドで `--kubeconfig` を明示的に指定します。

```bash
KC="--kubeconfig ~/.lima/falco/copied-from-guest/kubeconfig.yaml"
```

### 状態確認

```bash
make status
```

### Falco ログの確認

```bash
make logs
```

または直接実行します。

```bash
kubectl $KC logs -n falco -l app.kubernetes.io/name=falco -c falco --tail=20
```

## テストイベントの発生

### /etc/shadow の読み取り検知

```bash
kubectl $KC run test-shadow --image=busybox --restart=Never -- sh -c "cat /etc/shadow; sleep 5"
kubectl $KC logs -n falco -l app.kubernetes.io/name=falco -c falco --tail=5
kubectl $KC delete pod test-shadow
```

### コンテナ内でのコマンド実行検知

```bash
kubectl $KC run test-exec --image=busybox --restart=Never -- sh -c "whoami; ls /; sleep 3"
kubectl $KC logs -n falco -l app.kubernetes.io/name=falco -c falco --tail=10
kubectl $KC delete pod test-exec
```

## カスタムルールの適用

Helm values にカスタムルールファイルを追加します。

```bash
helm $KC upgrade falco falcosecurity/falco \
  --namespace falco \
  -f setup/helm-values/falco.yaml \
  -f <カスタムルールファイル>
```

## falcosidekick の有効化

```bash
helm $KC upgrade falco falcosecurity/falco \
  --namespace falco \
  -f setup/helm-values/falco.yaml \
  --set falcosidekick.enabled=true \
  --set falcosidekick.config.webhook.address="<webhook URL>"
```

## 環境の停止・再開

```bash
# 停止 (VM をシャットダウン、データは保持)
limactl stop falco

# 再開
limactl start falco
```
