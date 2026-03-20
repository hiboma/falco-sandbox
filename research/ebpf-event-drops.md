# Falco eBPF のイベント取りこぼし

## 結論

Falco はリングバッファが満杯になるとイベントを取りこぼします。CPU あたり 3,000 events/sec を超える高負荷時に発生しやすく、`buf_size_preset` の増加やルール最適化で緩和できます。

## 取りこぼしの仕組み

カーネルがシステムコール情報を共有リングバッファに書き込む際、バッファが満杯であればドロップします。Falco のメインイベントストリームはシングルスレッドで動作するため、ユーザースペース側の処理遅延がドロップに直結します。

## 検出方法

### ログ

```
Critical Falco internal: syscall event drop. N system calls dropped in last second.
```

### metrics

- `n_drops_buffer` - バッファ満杯によるドロップ (最も頻発)
- `scap.evts_drop_rate_sec` - リアルタイムドロップレート

## チューニング方法

### リングバッファサイズの調整

`buf_size_preset` で制御します。デフォルトは index `4` (8 MB/CPU) です。

| index | サイズ |
|---|---|
| 0 | 1 MB |
| 4 | 8 MB (デフォルト) |
| 6 | 32 MB |
| 7 | 64 MB |
| 10 | 512 MB |

kmod/ebpf は preset `5-6`、modern_ebpf は `6-7` が推奨されます。

### CPU/バッファ比率 (modern_ebpf のみ)

`cpus_for_each_buffer` を `4-6` に設定します。デフォルトは `2` (2 CPU で 1 バッファ) です。

### 失敗した syscall exit の除外

`drop_failed_exit: true` にすると、失敗した syscall exit をバッファに入れず負荷を軽減します。

### 監視対象 syscall の絞り込み

`base_syscalls.custom_set` で監視対象を限定し、不要なイベントの発生自体を抑制します。

## falco.yaml の設定項目

### syscall_event_drops (旧方式)

```yaml
syscall_event_drops:
  actions:
    - log
    - alert
```

### metrics (推奨、Falco 0.37.0+)

```yaml
metrics:
  enabled: true
  kernel_event_counters_enabled: true
```

## modern_ebpf の特性

BPF ring buffer を使用し、CPU とバッファの比率を柔軟に設定可能です。perf buffer よりメモリ消費が多い傾向がありますが、バッファ共有によりメモリ効率を高められます。

## 調査日

2026-03-20
