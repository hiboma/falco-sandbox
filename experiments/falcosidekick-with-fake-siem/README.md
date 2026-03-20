# falcosidekick + fake-siem 連携実験

Falco の検出イベントを falcosidekick 経由で外部 SIEM に転送する構成の検証です。
k3s 内に簡易 HTTP サーバー (fake-siem) を配置し、webhook でイベントを受信します。

## 構成

```
Falco (DaemonSet)
  → falcosidekick (Deployment)
    → webhook (HTTP POST)
      → fake-siem Pod (Python HTTP サーバー)
```

- Falco: syscall を監視し、ルールに一致するイベントを生成します
- falcosidekick: Falco のイベントを受け取り、設定された出力先に転送します
- fake-siem: webhook を受信し、JSON の内容を stdout に出力します

## 前提条件

[setup/README.md](../../setup/README.md) の手順で sandbox がセットアップ済みであること。

```bash
KC="--kubeconfig ~/.lima/falco/copied-from-guest/kubeconfig.yaml"
```

## 手順

### 1. fake-siem のデプロイ

```bash
kubectl $KC apply -f fake-siem.yaml
kubectl $KC get pods -n siem
```

`1/1 Running` になるまで待ちます。

### 2. falcosidekick の有効化

```bash
helm $KC upgrade falco falcosecurity/falco \
  --namespace falco \
  -f ../../setup/helm-values/falco.yaml \
  --set falcosidekick.enabled=true \
  --set falcosidekick.config.webhook.address="http://fake-siem.siem.svc.cluster.local:8080"
```

### 3. Pod の確認

```bash
kubectl $KC get pods -n falco
```

falco, falcosidekick が全て Running であることを確認します。

### 4. テストイベントの発生

```bash
kubectl $KC run test-shadow --image=busybox --restart=Never -- sh -c "cat /etc/shadow; sleep 5"
```

### 5. fake-siem のログ確認

```bash
kubectl $KC logs -n siem -l app=fake-siem --tail=20
```

以下のような出力が表示されれば成功です。

```
[2026-03-20T01:51:03Z] priority=Warning rule=Read sensitive file untrusted
  output: 01:51:03.239500323: Warning Sensitive file opened for reading by non-trusted program | file=/etc/shadow ...
  fields: {"container.id": "9cdb539235e4", "container.name": "test-shadow", "k8s.pod.name": "test-shadow", "proc.cmdline": "cat /etc/shadow", ...}
---
```

### 6. テスト Pod の削除

```bash
kubectl $KC delete pod test-shadow
```

## 受信データの構造

falcosidekick が webhook に送信する JSON の主要フィールドです。

| フィールド | 説明 | 例 |
|---|---|---|
| `priority` | アラートの重要度 | `Warning` |
| `rule` | 一致した Falco ルール名 | `Read sensitive file untrusted` |
| `output` | Falco が生成した出力文字列 | `Sensitive file opened for reading...` |
| `output_fields.container.id` | コンテナ ID | `9cdb539235e4` |
| `output_fields.container.name` | コンテナ名 | `test-shadow` |
| `output_fields.k8s.pod.name` | Pod 名 | `test-shadow` |
| `output_fields.k8s.ns.name` | Namespace | `default` |
| `output_fields.proc.cmdline` | 実行されたコマンド | `cat /etc/shadow` |
| `output_fields.proc.name` | プロセス名 | `cat` |
| `output_fields.user.name` | 実行ユーザー | `root` |
| `output_fields.fd.name` | アクセスされたファイル | `/etc/shadow` |

## クリーンアップ

```bash
kubectl $KC delete -f fake-siem.yaml
helm $KC upgrade falco falcosecurity/falco \
  --namespace falco \
  -f ../../setup/helm-values/falco.yaml \
  --set falcosidekick.enabled=false
```

## 実際の SIEM への接続

falcosidekick は webhook 以外にも多数の出力先をサポートしています。
`falcosidekick.config.webhook.address` を SIEM のエンドポイントに差し替えるか、専用の出力設定を使用します。

- Elasticsearch: `falcosidekick.config.elasticsearch.hostPort`
- Splunk: `falcosidekick.config.splunk.hostPort`
- Datadog: `falcosidekick.config.datadog.apiKey`
- Kafka: `falcosidekick.config.kafka.hostPort`
- AWS CloudWatch: `falcosidekick.config.aws.cloudwatchlogs.*`

全出力先の一覧: https://github.com/falcosecurity/charts/tree/master/charts/falcosidekick

## 実験レポート

- [execve-detection.md](./execve-detection.md) - コンテナ内 execve(2) 検出実験
