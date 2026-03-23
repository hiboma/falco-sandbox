# Falco OSS ローカル検証 - 試行記録

## 環境

- macOS Darwin 24.6.0 (Apple Silicon / arm64)
- minikube v1.38.1
- QEMU (qemu-system-aarch64)
- Helm
- Falco 0.43.0 (Helm chart: falcosecurity/falco)

## 試行 1: minikube v1.33.1 + QEMU (builtin network)

- `minikube start --driver=qemu --memory=4096 --cpus=2`
- 結果: API サーバーが起動タイムアウト (`GUEST_START: failed to start node`)
- 原因: minikube のバージョンが古い

## 試行 2: minikube v1.38.1 にアップグレード

- `brew upgrade minikube` で v1.38.1 に更新
- `minikube start --driver=qemu --memory=4096 --cpus=2`
- 結果: クラスタ起動に成功

## 試行 3: Falco + Modern eBPF ドライバー

- `helm install falco falcosecurity/falco --set driver.kind=modern_ebpf --set tty=true`
- 結果: 失敗
- エラー: `libbpf: prog 't_hotplug': failed to find kernel BTF type ID of 'sys_exit': -3`
- 原因: minikube カーネル (6.6.95) の BTF に `sys_exit` シンボルが含まれていない

## 試行 4: Falco + kmod (カーネルモジュール) ドライバー

- `helm upgrade falco falcosecurity/falco --set driver.kind=kmod --set tty=true`
- 結果: 失敗
- ドライバーのダウンロードは成功 (`falco_minikube_6.6.95_1_1.38.0.ko`)
- エラー: `Unable to insmod module` (exit status 1)
- 原因: コンテナ内でのカーネルモジュールロード権限が不足

## 試行 5: Falco + Legacy eBPF ドライバー

- `helm upgrade falco falcosecurity/falco --set driver.kind=ebpf --set tty=true`
- ドライバーのダウンロードとシンボリックリンクは成功 (`falco_minikube_6.6.95_1_1.38.0.o`)
- 結果: 失敗
- エラー: `bpf_load_program() event=raw_tracepoint/filler/terminate_filler: Operation not permitted`
- 原因: eBPF プログラムのロードに必要な権限がコンテナに付与されていない

## 試行 6: minikube リソース増量 (6GB / 4 CPUs)

- `minikube start --driver=qemu --memory=6144 --cpus=4`
- 結果: クラスタ起動には成功するが、kubectl が TLS タイムアウトを頻発
- `minikube ssh` 経由では VM 内の Pod は全て Ready
- 原因: QEMU builtin network の不安定さ

## 試行 7: socket_vmnet + QEMU dedicated network

- `brew install socket_vmnet && sudo brew services start socket_vmnet`
- `minikube start --driver=qemu --network=socket_vmnet --memory=6144 --cpus=4`
- 結果: kubectl 接続が安定した（TLS タイムアウト解消）
- ネットワーク問題は解決

## 試行 8: socket_vmnet + Modern eBPF (privileged)

- `helm install falco ... --set driver.kind=modern_ebpf --set falco.privileged=true`
- 結果: 失敗
- エラー: `libbpf: prog 't_hotplug': failed to find kernel BTF type ID of 'sys_exit': -3`
- 原因: 試行 3 と同じ。minikube カーネルの BTF の問題であり、権限とは無関係

## 試行 9: socket_vmnet + Legacy eBPF (Docker ランタイム)

- `helm upgrade falco ... --set driver.kind=ebpf --set falco.privileged=true`
- sysctl で `kernel.unprivileged_bpf_disabled=0`, `kernel.perf_event_paranoid=0` に緩和
- 結果: 失敗
- エラー: `bpf_load_program() ... Operation not permitted`
- 調査: `docker inspect` で `"Privileged": false` を確認
- 原因: minikube の Docker ランタイムが Kubernetes の `privileged: true` を Docker レベルで反映していなかった

## 試行 10: containerd ランタイムに切り替え + Legacy eBPF

- `minikube start --driver=qemu --network=socket_vmnet --memory=6144 --cpus=4 --container-runtime=containerd`
- `helm install falco ... --set driver.kind=ebpf`
- `crictl inspect` で `"privileged": true` を確認（containerd では正しく反映）
- sysctl も緩和済み
- 結果: 失敗
- エラー: `bpf_load_program() ... Operation not permitted`
- 原因: privileged は反映されていたが、BPF ロードがまだ拒否される

## 試行 11: containerd + kmod ドライバー

- `helm upgrade falco ... --set driver.kind=kmod`
- ドライバーのダウンロードは成功
- VM 上で直接 `sudo insmod` を実行
- 結果: 失敗
- エラー: `Unknown symbol in module`
- dmesg 確認:
  - `falco: Unknown symbol tracepoint_probe_unregister (err -2)`
  - `falco: Unknown symbol for_each_kernel_tracepoint (err -2)`
  - `falco: Unknown symbol tracepoint_probe_register (err -2)`
- 原因: minikube のカスタムカーネルが tracepoint シンボルをエクスポートしていない

## 結論: minikube カーネルの制約

minikube のカスタムカーネル (6.6.95) には以下の制約があり、全ドライバーで Falco が動作しない。

| ドライバー | 失敗原因 |
|---|---|
| modern_ebpf | BTF に `sys_exit` シンボルが未定義 |
| ebpf (legacy) | privileged コンテナでも `bpf_load_program()` が `Operation not permitted` |
| kmod | カーネルが `tracepoint_probe_register` 等のシンボルをエクスポートしていない |

minikube のカーネルは Falco が必要とする tracepoint / BTF インターフェースを提供していない。
標準的な Linux カーネル（Ubuntu 等）を持つ VM 環境が必要。

## 試行 12: Lima + k3s + Modern eBPF -- 成功

- `limactl start --name=falco template://k3s --cpus=4 --memory=6`
- VM ドライバー: vz (Apple Virtualization Framework)
- カーネル: Ubuntu 6.8.0-63-generic (標準カーネル)
- `export KUBECONFIG="$HOME/.lima/falco/copied-from-guest/kubeconfig.yaml"`
- `helm install falco falcosecurity/falco --namespace falco --create-namespace --set driver.kind=modern_ebpf --set tty=true`
- 結果: **成功** (Pod 2/2 Running)
- Modern eBPF プローブが正常にロードされた
- テスト: `kubectl run test-pod --image=busybox --restart=Never -- sh -c "cat /etc/shadow"` で `/etc/shadow` の読み取りを検知
- 警告 (無視可): arm64 カーネルで `creat` / `open` の TOCTOU 緩和が非対応だが、検出には影響しない

## 参考

- socket_vmnet: インストール済み、起動済み (`sudo brew services start socket_vmnet`)
- minikube v1.38.1、QEMU、kubectl、Helm: 全てインストール済み
- Lima v1.2.1: インストール済み

