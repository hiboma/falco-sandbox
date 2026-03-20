# sandbox の構築手順

## 前提条件

- macOS (Apple Silicon / arm64)
- Homebrew

## ツールのインストール

```bash
brew install lima helm kubectl
```

## 自動セットアップ

プロジェクトルートから以下を実行します。

```bash
make setup
```

内部で `setup/install.sh` が実行され、以下を行います。

1. Lima + k3s VM の起動 (vz ドライバー, Ubuntu カーネル)
2. Falco Helm chart のインストール (modern_ebpf ドライバー)
3. Pod の Ready 待ち

## 手動セットアップ

### 1. Lima + k3s の起動

```bash
limactl start --name=falco template://k3s --cpus=4 --memory=6
```

### 2. Falco のインストール

```bash
KC="--kubeconfig ~/.lima/falco/copied-from-guest/kubeconfig.yaml"

helm repo add falcosecurity https://falcosecurity.github.io/charts
helm repo update

helm $KC install falco falcosecurity/falco \
  --namespace falco \
  --create-namespace \
  -f setup/helm-values/falco.yaml
```

### 3. 起動確認

```bash
kubectl $KC get pods -n falco
```

`2/2 Running` になれば成功です。

## 環境の停止・再開・削除

```bash
# 停止
limactl stop falco

# 再開
limactl start falco

# 削除 (全データ消失)
make teardown
```

## minikube では動作しない理由

minikube のカスタムカーネル (6.6.95) は Falco が必要とする tracepoint / BTF インターフェースを提供していないため、全ドライバーで動作しません。詳細は [docs/troubleshooting.md](../docs/troubleshooting.md) を参照してください。
