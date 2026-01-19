# https://medium.com/htc-research-engineering-blog/monitoring-kubernetes-clusters-with-grafana-e2a413febefd
NAMESPACE ?= format-monitoring

# configuration tasks
create_namespace:
	@ echo "Create monitoring namespace"
	@ kubectl apply -f base/config/namespace.yml

configure_namespace:
	@ echo "Setting ${NAMESPACE} as context"
	@ kubectl config set-context --current --namespace=${NAMESPACE}

# this must be used for all the environments and separately
# note: this will be used only once; most probably in a one-off script by terraform
configure_secrets: configure_namespace
	@ echo "Configuring Grafana password"
	@ kubectl create secret generic grafana --from-literal=password=${password}

# this should only be used when necessary
update_secret: configure_namespace
	@ echo "Updating secret ${secret_name}"
	@ kubectl patch secret ${secret_name} -p='${patch}'
# end - configuration tasks

# k8s deployment tasks
configure_clusterrole:
	@ kubectl create clusterrolebinding cluster-admin-binding --clusterrole=cluster-admin --user=${email}

install_prometheus:
	@ echo "Deploy Prometheus"
	@ kubectl apply -f base/prometheus/rbac.yml
	@ kubectl apply -f base/prometheus/config.yml
	@ kubectl apply -f base/prometheus/deployment.yml
	@ kubectl apply -f base/prometheus/service.yml

install_grafana:
	@ echo "Deploy Grafana (${env})"
	@ kubectl apply -f base/grafana/deployment.yml
	@ kubectl apply -f overrides/${env}/ingress.yml
	@ kubectl apply -f base/grafana/service.yml
	@ echo "Enable Kubernetes App in Grafana through http://{GRAFANA_IP}/plugins/grafana-kubernetes-app/"

install_metrics:
	@ echo "Deploy state metrices"
	@ kubectl apply -f base/config/node.exporter.yml
	@ kubectl apply -f base/state.metrics/deployment.yml
	@ kubectl apply -f base/state.metrics/rbac.yml

# should not be used unless absolutely necessary - deletes the service entirely with all resources
clean:
	@ echo "Deleting all resources from ${NAMESPACE} namespace"
	@ kubectl config set-context --current --namespace=${NAMESPACE}
	@ kubectl delete namespace ${NAMESPACE}
# end k8s deployment tasks
