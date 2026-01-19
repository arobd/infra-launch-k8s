NAMESPACE ?= format-webapp
IMG_NAME ?= format/webapp

# version based tags
# denotes a tag originated from last annotated tag
DIFF_TAG ?= ${shell git describe}
# denotes a proper tag, used for production image tagging
PRD_TAG ?= ${shell git describe --abbrev=0}
DEV_TAG ?= ${DIFF_TAG}-${CI_PIPELINE_IID}

# projects
DEV_PROJECT ?= mycompany-format-dev
STG_PROJECT ?= mycompany-format-stg
PRD_PROJECT ?= mycompany-format-prd

# image paths
GCP_REGISTRY_HOST ?= gcr.io
DEV_IMG_PATH ?= ${GCP_REGISTRY_HOST}/${DEV_PROJECT}/${IMG_NAME}
STG_IMG_PATH ?= ${GCP_REGISTRY_HOST}/${STG_PROJECT}/${IMG_NAME}
PRD_IMG_PATH ?= ${GCP_REGISTRY_HOST}/${PRD_PROJECT}/${IMG_NAME}

# images
DEV_IMG ?= ${DEV_IMG_PATH}:${DEV_TAG}
STG_IMG ?= ${STG_IMG_PATH}:${DEV_TAG}
PRD_IMG ?= ${PRD_IMG_PATH}:${PRD_TAG}
LATEST_STG_IMG ?= ${STG_IMG_PATH}:latest

# temp dir
TMP_DIR ?= $(shell pwd)/tmp/

# configuration tasks
configure_namespace:
	@ echo "Setting ${NAMESPACE} as context"
	@ kubectl config set-context --current --namespace=${NAMESPACE}

# should only be invoked by ci-cd pipeline
configure:
	@ gcloud auth activate-service-account --key-file ${GCLOUD_SA_KEY}
	@ gcloud container clusters get-credentials ${cluster} ${location} --project ${project}
	@ kubectl config set-context --current --namespace=${NAMESPACE}

configure_cache_host: configure_namespace
	@ echo "Configuring cache host"
	@ kubectl create secret generic cache --from-literal=host=${cache_host}

configure_prd_cert: configure_namespace
	@ echo "Attaching production SSL certificate as secrets"
	@ kubectl create secret tls format-webapp-prd-cert --cert ${cert} --key ${key}
# end - configuration tasks

# docker image build tasks
# the same built image will be used by staging env as well
.PHONY: build_dev
build_dev:
	@ echo "Building dev docker image for version ${DEV_TAG}"
	@ docker build -t ${DEV_IMG} .
# end - docker image build tasks

# docker publish image tasks
.PHONY: publish_dev
publish_dev: build_dev
	@ echo "Publishing image to dev registry"
	@ docker push ${DEV_IMG}
	@ echo "Done publishing: ${DEV_IMG}"

# this step - instead of building again, promotes the same image
# the version tag remains the same as stg
.PHONY: publish_stg
publish_stg:
	@ echo "Promoting dev image to stg registry"
	@ gcloud container images add-tag ${DEV_IMG} ${STG_IMG}  --quiet
	# this helps during prd promotion to tag latest stg image
	@ gcloud container images add-tag ${DEV_IMG} ${LATEST_STG_IMG}  --quiet
	@ echo "Done promoting: ${DEV_IMG} to: ${STG_IMG} and ${LATEST_STG_IMG}"

# since production publish is initiated via tags, at that moment it overrides
# the tag that was used in stg and dev, obtained via git describe. hence it has
# to be fetched from registry and used from there.
.PHONY: publish_prd
publish_prd:
	@ echo "Promoting latest stg image to prd registry with final tag: ${PRD_TAG}"
	@ gcloud container images add-tag ${LATEST_STG_IMG} ${PRD_IMG}  --quiet
	@ echo "Done promoting: ${LATEST_STG_IMG} to: ${PRD_IMG}"
# end - docker publish image tasks

# k8s deployment tasks
install: 
	@ echo "Deploying webapp image: ${IMG} into ${env} cluster"
	@ kustomize build deployment/overrides/${env} |\
	  sed 's|IMAGE_PLACEHOLDER|${IMG}|g' | kubectl apply -f -

install_dev:
	@ $(MAKE) install env=dev IMG=${DEV_IMG}

install_stg:
	@ $(MAKE) install env=stg IMG=${STG_IMG}

install_prd:
	@ $(MAKE) install env=prd IMG=${PRD_IMG}

# should not be used unless absolutely necessary - deletes the service entirely with all resources
clean:
	@ echo "Deleting all resources from Kubernetes Cluster"
	@ kubectl config set-context --current --namespace=${NAMESPACE}
	@ kubectl delete namespace ${NAMESPACE}

restart:
	@ echo "Restarting the services by recreating the pods"
	@ kubectl scale --replicas=0 deployment/format-webapp-deployment
	@ kubectl scale --replicas=2 deployment/format-webapp-deployment

recreate_ingress:
	@ echo "Recreating ingress for ${env}"
	@ kubectl delete -f deployment/overrides/${env}/ingress.yml
	@ kubectl delete -f deployment/overrides/${env}/config/cert.yml
	@ kubectl apply -f deployment/overrides/${env}/config/cert.yml
	@ kubectl apply -f deployment/overrides/${env}/ingress.yml

# re-deploys into dev cluster; should not be used without absolute necessary
reinstall_dev:
	@ echo "Reinstalling for dev cluster"
	@ make clean configure_namespace install_dev
# end - k8s deployment tasks
