# 環境構成図

## 全体構成

```mermaid
graph TB
    subgraph macOS ["macOS Host"]
        Lima["Lima (vz driver)"]
        kubectl["kubectl / helm"]
    end

    subgraph VM ["Lima VM (Ubuntu 6.8.0-63-generic)"]
        subgraph k3s ["k3s cluster"]
            subgraph ns_falco ["falco namespace"]
                Falco["Falco DaemonSet"]
                Sidekick["falcosidekick Deployment"]
            end
            subgraph ns_default ["default namespace"]
                Workload["Workload Pods"]
            end
        end
        Kernel["Linux Kernel + Modern eBPF probe"]
    end

    kubectl -- "kubeconfig" --> k3s
    Workload -- "syscall" --> Kernel
    Kernel -- "eBPF event" --> Falco
    Falco -- "gRPC" --> Sidekick
    Sidekick -- "webhook / Kafka / etc." --> External["External SIEM"]
```

## コンポーネント

| コンポーネント | 説明 |
|---|---|
| Lima | macOS 上で Linux VM を実行します。vz (Apple Virtualization Framework) ドライバーを使用します |
| k3s | 軽量 Kubernetes ディストリビューションです。Lima VM 内で動作します |
| Falco | DaemonSet として各ノードで動作し、Modern eBPF プローブで syscall を監視します |
| falcosidekick | Falco のイベントを外部サービスに転送します (オプション) |

## ドライバー

Modern eBPF (Linux 5.8+) を使用します。minikube のカスタムカーネルでは BTF / tracepoint の制約により動作しないため、Ubuntu カーネルを提供する Lima を採用しています。

## ネットワーク

Lima の vz ドライバーは macOS のネイティブ仮想化を使用するため、QEMU + builtin network で発生する TLS タイムアウト問題は発生しません。
