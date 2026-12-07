# Roboshop Helm. Each app is its own chart and its own release.
#   make install-cart ENV=dev
#   make install ENV=dev

ENV ?= dev
ENV_DIR := env-$(ENV)

NAMESPACE := $(shell awk '\
  $$0 ~ /^namespace:/ { in_ns=1; next } \
  in_ns && $$0 ~ /^[^ \#]/ { in_ns=0 } \
  in_ns && $$1 == "name:" { print $$2; exit } \
' $(ENV_DIR)/common.yaml)

APPS := frontend catalogue user cart shipping payment ratings orders notification

DB_VALUES := \
	-f $(ENV_DIR)/common.yaml \
	-f $(ENV_DIR)/mongodb.yaml \
	-f $(ENV_DIR)/mysql.yaml \
	-f $(ENV_DIR)/redis.yaml \
	-f $(ENV_DIR)/rabbitmq.yaml

.DEFAULT_GOAL := help
.PHONY: help lint lint-db template template-db install install-db install-app uninstall uninstall-db \
	$(addprefix lint-,$(APPS)) \
	$(addprefix template-,$(APPS)) \
	$(addprefix install-,$(APPS)) \
	$(addprefix uninstall-,$(APPS))

help:
	@echo "ENV=$(ENV)  namespace=$(NAMESPACE)"
	@echo ""
	@echo "  make install-cart      one app release (also catalogue, user, frontend, ...)"
	@echo "  make install-db        mongodb, mysql, redis, rabbitmq"
	@echo "  make install           install-db, then each app release"
	@echo "  make template-cart     render one chart"
	@echo "  make template          render db and every app"
	@echo "  make lint              lint db and every app"
	@echo "  make uninstall         remove every app release, then db"
	@echo ""
	@echo "Another environment: make install-cart ENV=qa"

lint-db:
	helm lint db $(DB_VALUES)

template-db:
	@helm template db ./db --namespace $(NAMESPACE) $(DB_VALUES)

install-db:
	helm upgrade --install db ./db \
		--namespace $(NAMESPACE) \
		--create-namespace \
		$(DB_VALUES)
	kubectl label namespace $(NAMESPACE) app.kubernetes.io/part-of=roboshop --overwrite >/dev/null \
		|| echo "db release installed; namespace label was not applied"

uninstall-db:
	helm uninstall db --namespace $(NAMESPACE)

define APP_RULES
lint-$(1):
	helm lint $(1) -f $(ENV_DIR)/common.yaml -f $(ENV_DIR)/$(1).yaml

template-$(1):
	@helm template $(1) ./$(1) --namespace $(NAMESPACE) -f $(ENV_DIR)/common.yaml -f $(ENV_DIR)/$(1).yaml

install-$(1):
	helm upgrade --install $(1) ./$(1) \
		--namespace $(NAMESPACE) \
		--create-namespace \
		-f $(ENV_DIR)/common.yaml \
		-f $(ENV_DIR)/$(1).yaml

uninstall-$(1):
	helm uninstall $(1) --namespace $(NAMESPACE)
endef

$(foreach app,$(APPS),$(eval $(call APP_RULES,$(app))))

lint: lint-db $(addprefix lint-,$(APPS))
template: template-db $(addprefix template-,$(APPS))
install-app: $(addprefix install-,$(APPS))
install: install-db install-app
uninstall: $(addprefix uninstall-,$(APPS)) uninstall-db
