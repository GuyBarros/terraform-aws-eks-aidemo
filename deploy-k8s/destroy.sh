kubectl delete secret token-exchange-env
kubectl delete -f deploy-k8s/token-exchange.yaml

kubectl delete secret user-mcp-env
kubectl delete -f deploy-k8s/service-defaults-user-mcp.yaml
kubectl delete -f deploy-k8s/user-mcp.yaml

kubectl delete secret ai-agent-env
kubectl delete -f deploy-k8s/ai-agent.yaml

kubectl delete secret web-env 
kubectl delete -f deploy-k8s/web-app.yaml

kubectl delete configmap opa-mcp-authz-policy 
kubectl delete -f deploy-k8s/opa-mcp-authz.yaml

kubectl delete -f deploy-k8s/consul-mcp-authz.yaml

kubectl delete -f deploy-k8s/service-defaults-agent-opa.yaml 
kubectl delete -n opa -f deploy-k8s/opa-server.yaml
kubectl delete ns opa

kubectl delete -f deploy-k8s/opa-gov-api.yaml                                 
kubectl delete -f deploy-k8s/service-defaults-agent-opa-gov.yaml 

kubectl delete secret wx-gov-api-env
kubectl delete -f deploy-k8s/service-defaults-agent-wx-gov.yaml 
kubectl delete -f deploy-k8s/wx-gov-api.yaml

kubectl delete -f deploy-k8s/web-app-gateway.yaml

kubectl delete -f deploy-k8s/service-intentions.yaml
kubectl delete -f deploy-k8s/mesh.yaml
kubectl delete -f deploy-k8s/proxy-defaults.yaml