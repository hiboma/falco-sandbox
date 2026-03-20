# falcosidekick のキューイング能力

## 結論

falcosidekick は内部キュー/バッファを持たない軽量なイベントルーターです。出力先障害時のイベント保全が必要な場合は、Kafka / RabbitMQ / NATS 等を中間に挟む構成が推奨されます。

## 調査結果

### 内部バッファ

falcosidekick は汎用的な内部キューを持っていません。イベント処理は fire-and-forget パターンで、Falco から HTTP POST で受信したイベントを goroutine で即座に非同期ディスパッチします。

一部の出力先 (Elasticsearch, Wavefront, AWS SecurityLake) にはスループット向上目的の batcher が存在しますが、障害時のバッファリングではありません。

### 出力先ダウン時の挙動

イベントは即座にドロップされます。`outputs/client.go` の `sendRequest` メソッドではエラーログとメトリクス記録のみで、リトライも Dead Letter Queue も存在しません。

### リトライ機能

falcosidekick 自体にリトライ機能はありません。

### 配信保証が必要な場合の構成

```
Falco → falcosidekick → Kafka → SIEM
```

falcosidekick は Kafka, RabbitMQ, NATS 等への出力をサポートしているため、メッセージキューを中間に挟むことで配信保証を確保します。

## 関連 GitHub Issues

- [#297 Falcosidekick caching](https://github.com/falcosecurity/falcosidekick/issues/297) - 出力先ダウン時のキャッシュ要望。lifecycle/rotten で放置されています
- [#963 Improve Outputs throughput handling](https://github.com/falcosecurity/falcosidekick/issues/963) - HTTP クライアント再利用等が実装されました。長期目標は v3 に先送りされています
- [#988 Buffer alarms if an output is unreachable](https://github.com/falcosecurity/falcosidekick/issues/988) - メンテナは falcosidekick 自体へのバッファリング実装を見送り、Kafka 等の利用を推奨しています

## 調査日

2026-03-20
