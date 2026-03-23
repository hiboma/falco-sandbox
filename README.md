# falco-sandbox

macOS (Apple Silicon) で Falco OSS をローカル検証するためのサンドボックス環境です。

## 構成

```
falco-sandbox/
├── CLAUDE.md                          # Claude Code 操作ルール
├── README.md                          # このファイル
├── Makefile                           # sandbox 構築・破棄の自動化
├── .claude/
│   └── skills/sandbox-setup.md         # Claude Code による自動構築スキル
├── setup/
│   ├── README.md                      # 構築手順の詳細
│   ├── install.sh                     # 一括セットアップスクリプト
│   ├── teardown.sh                    # 環境削除スクリプト
│   └── helm-values/
│       └── falco.yaml                 # Falco の Helm values
├── docs/
│   ├── usage.md                       # sandbox の利用方法
│   ├── architecture.md                # 環境構成図
│   └── troubleshooting.md             # トラブルシューティング (minikube 非対応の経緯等)
├── experiments/
│   ├── _template/                     # 実験ディレクトリのテンプレート
│   ├── falcosidekick-with-fake-siem/  # falcosidekick + fake-siem 連携実験
│   └── execve-stress-test/            # eBPF リングバッファ負荷試験
└── research/
    └── falcosidekick-queuing.md       # falcosidekick のキューイング調査
```

## クイックスタート

```bash
make setup
```

または手動で構築する場合は [setup/README.md](setup/README.md) を参照してください。

## ドキュメント

| ドキュメント | 説明 |
|---|---|
| [setup/README.md](setup/README.md) | sandbox の構築手順 |
| [docs/usage.md](docs/usage.md) | sandbox の利用方法 |
| [docs/architecture.md](docs/architecture.md) | 環境構成図 |
| [docs/troubleshooting.md](docs/troubleshooting.md) | トラブルシューティング |

## 実験

| 実験 | 説明 |
|---|---|
| [falcosidekick-with-fake-siem](experiments/falcosidekick-with-fake-siem/) | falcosidekick + webhook + fake-siem 連携 |
| [execve-stress-test](experiments/execve-stress-test/) | eBPF リングバッファ負荷試験 |

## 調査

| 調査 | 説明 |
|---|---|
| [falcosidekick-queuing](research/falcosidekick-queuing.md) | falcosidekick のキューイング能力 |
| [ebpf-event-drops](research/ebpf-event-drops.md) | Falco eBPF のイベント取りこぼし |

## バージョン情報

| ツール | バージョン |
|---|---|
| Lima | 1.2.1 |
| k3s | v1.34.5+k3s1 |
| Falco | 0.43.0 |
| カーネル | 6.8.0-63-generic (Ubuntu) |
| ドライバー | modern_ebpf |

## ライセンス

[MIT License](LICENSE)
