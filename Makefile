# Roboshop Helm. Pick an environment directory with ENV (env-dev, env-qa, ...).
#   make install ENV=dev
#   make template ENV=qa

ENV ?= dev
ENV_DIR := env-$(ENV)

NAMESPACE := $(shell awk '\
  $$0 ~ /^namespace:/ { in_ns=1; next } \
  in_ns && $$0 ~ /^[^ \#]/ { in_ns=0 } \
  in_ns && $$1 == "name:" { print $$2; exit } \
' $(ENV_DIR)/common.yaml)

DB_VALUES := \
	-f $(ENV_DIR)/common.yaml \
	-f $(ENV_DIR)/mongodb.yaml \
	-f $(ENV_DIR)/mysql.yaml \
	-f $(ENV_DIR)/redis.yaml \
	-f $(ENV_DIR)/rabbitmq.yaml

APP_VALUES := \
	-f $(ENV_DIR)/common.yaml \
	-f $(ENV_DIR)/frontend.yaml \
	-f $(ENV_DIR)/catalogue.yaml \
	-f $(ENV_DIR)/user.yaml \
	-f $(ENV_DIR)/cart.yaml \
	-f $(ENV_DIR)/shipping.yaml \
	-f $(ENV_DIR)/payment.yaml \
	-f $(ENV_DIR)/ratings.yaml \
	-f $(ENV_DIR)/orders.yaml \
	-f $(ENV_DIR)/notification.yaml

.DEFAULT_GOAL := help
.PHONY: help lint template install install-db install-app uninstall

help:
	@echo "ENV=$(ENV)  namespace=$(NAMESPACE)"
	@echo ""
	@echo "  make lint              helm lint both charts"
	@echo "  make template          render both charts"
	@echo "  make install-db        upgrade --install the db release"
	@echo "  make install-app       upgrade --install the roboshop release"
	@echo "  make install           install-db, then install-app"
	@echo "  make uninstall         remove both releases"
	@echo ""
	@echo "Another environment: make install ENV=qa"

lint:
	helm lint db $(DB_VALUES)
	helm lint roboshop $(APP_VALUES)

template:
	helm template db ./db --namespace $(NAMESPACE) $(DB_VALUES)
	helm template roboshop ./roboshop --namespace $(NAMESPACE) $(APP_VALUES)

install-db:
	helm upgrade --install db ./db \
		--namespace $(NAMESPACE) \
		--create-namespace \
		$(DB_VALUES)
	kubectl label namespace $(NAMESPACE) app.kubernetes.io/part-of=roboshop --overwrite >/dev/null \
		|| echo "db release installed; namespace label was not applied"

install-app:
	helm upgrade --install roboshop ./roboshop \
		--namespace $(NAMESPACE) \
		$(APP_VALUES)

install: install-db install-app

uninstall:
	helm uninstall roboshop --namespace $(NAMESPACE)
	helm uninstall db --namespace $(NAMESPACE)
