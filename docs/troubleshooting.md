# トラブルシューティング

## minikube で Falco が動作しない

minikube のカスタムカーネル (6.6.95) は Falco が必要とするインターフェースを提供していません。

| ドライバー | エラー | 原因 |
|---|---|---|
| modern_ebpf | `failed to find kernel BTF type ID of 'sys_exit': -3` | BTF に sys_exit シンボルが未定義 |
| ebpf (legacy) | `bpf_load_program() ... Operation not permitted` | privileged コンテナでも BPF ロードが拒否される |
| kmod | `Unknown symbol tracepoint_probe_register` | カーネルが tracepoint シンボルをエクスポートしていない |

Lima は標準の Ubuntu カーネルを使用するため、これらの問題は発生しません。

詳細な試行記録は [minikube-trial-record.md](./minikube-trial-record.md) を参照してください。

## minikube の QEMU builtin network が不安定

QEMU の builtin network は kubectl の TLS タイムアウトを引き起こします。`socket_vmnet` をインストールして dedicated network を使用することで解決します。

```bash
brew install socket_vmnet
sudo brew services start socket_vmnet
minikube start --driver=qemu --network=socket_vmnet
```

ただし、本 sandbox では Lima (vz ドライバー) を使用するため、この問題は発生しません。

## Falco Pod が CrashLoopBackOff になる

### ドライバーの問題

```bash
KC="--kubeconfig ~/.lima/falco/copied-from-guest/kubeconfig.yaml"
kubectl $KC logs -n falco -l app.kubernetes.io/name=falco -c falco --tail=20
```

`Error: Initialization issues during scap_init` が表示される場合、eBPF プローブのロードに失敗しています。カーネルが Modern eBPF の要件 (Linux 5.8+, BTF 対応) を満たしているか確認してください。

```bash
limactl shell falco uname -r
```

### リソース不足

Lima VM のリソースを確認します。

```bash
limactl list
```

Falco は最低 2 CPU / 4 GB メモリを推奨しています。

## Lima VM が起動しない

```bash
limactl list
limactl delete falco
make setup
```

## Falco のログに TOCTOU 警告が出る

```
libpman: failure while attaching TOCTOU mitigation program for 'creat' system call
```

arm64 カーネルでは `creat` / `open` の TOCTOU 緩和が非対応です。検出自体には影響しないため、無視して問題ありません。
