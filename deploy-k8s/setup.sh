kubectl apply -f deploy-k8s/proxy-defaults.yaml
kubectl apply -f deploy-k8s/mesh.yaml

kubectl create secret generic token-exchange-env \
  --from-file=.env=deploy-k8s/token-exchange.env
kubectl apply -f deploy-k8s/token-exchange.yaml

kubectl create secret generic user-mcp-env \
  --from-file=.env=deploy-k8s/user-mcp.env
kubectl apply -f deploy-k8s/user-mcp.yaml

kubectl create secret generic ai-agent-env \
  --from-file=.env=deploy-k8s/ai-agent.env
kubectl apply -f deploy-k8s/ai-agent.yaml
kubectl apply -f deploy-k8s/ai-agent-config.yaml

kubectl create secret generic web-env \
  --from-file=.env=deploy-k8s/web-app.env
kubectl apply -f deploy-k8s/web-app.yaml

kubectl create ns opa
kubectl apply -n opa -f deploy-k8s/opa-server.yaml

kubectl apply -f deploy-k8s/web-app-gateway.yaml

kubectl apply -f deploy-k8s/service-intentions.yaml