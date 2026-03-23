KC := --kubeconfig $(HOME)/.lima/falco/copied-from-guest/kubeconfig.yaml

.PHONY: setup teardown status logs

setup:
	bash setup/install.sh

teardown:
	bash setup/teardown.sh

status:
	limactl list
	@echo "---"
	kubectl $(KC) get pods -A

logs:
	kubectl $(KC) logs -n falco -l app.kubernetes.io/name=falco -c falco --tail=20
