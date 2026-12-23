# Solar System on Kubernetes

A lightweight microservices Solar System for Minikube. Each celestial body runs as its own service, and the frontend combines them into one visualization.

- Earth, Mars, and Jupiter orbit the Sun.
- The Moon orbits Earth.
- Each service has its own namespace, Deployment, and Service.

## Prerequisites

- Docker
- Minikube
- kubectl

## Deploy on Kubernetes

Start Minikube:

```bash
minikube start
```

Build the images inside Minikube:

```bash
eval "$(minikube docker-env)"

docker build -t solar-system-sun:latest ./sun
docker build -t solar-system-earth:latest ./earth
docker build -t solar-system-moon:latest ./moon
docker build -t solar-system-mars:latest ./mars
docker build -t solar-system-jupiter:latest ./jupiter
docker build -t solar-system-frontend:latest ./frontend
```

Apply the manifests:

```bash
kubectl apply -f sun/kubernetes/
kubectl apply -f earth/kubernetes/
kubectl apply -f moon/kubernetes/
kubectl apply -f mars/kubernetes/
kubectl apply -f jupiter/kubernetes/
kubectl apply -f frontend/kubernetes/
```

Wait until every Deployment is ready:

```bash
kubectl rollout status deployment/sun -n sun
kubectl rollout status deployment/earth -n earth
kubectl rollout status deployment/moon -n moon
kubectl rollout status deployment/mars -n mars
kubectl rollout status deployment/jupiter -n jupiter
kubectl rollout status deployment/frontend -n frontend
```

You can also deploy everything with:

```bash
./scripts/deploy-local.sh
```

## Open the application

```bash
minikube service frontend -n frontend
```

The frontend Service is a NodePort on `30080`. You can also use:

```bash
kubectl port-forward -n frontend svc/frontend 8080:80
```

Then open [http://127.0.0.1:8080](http://127.0.0.1:8080).

## Screenshots

Solar System running on Kubernetes:

![Solar System application](docs/screenshots/solar-system.png)

Planets continue to orbit after deploy:

![Solar System orbits](docs/screenshots/solar-system-orbits.png)

Namespaces, Deployments, Pods, and the frontend Service:

![Kubernetes resources](docs/screenshots/kubernetes-status.png)

## Verify the cluster

```bash
kubectl get ns
kubectl get deploy -A
kubectl get pods -A
kubectl get svc -n frontend
```

Each microservice should show `2/2` ready replicas, and every Pod should be `Running`.

## Update one microservice

To change a planet, edit only that service. For example, update `earth/style.css`, rebuild the Earth image, and restart only the Earth Deployment:

```bash
eval "$(minikube docker-env)"
docker build -t solar-system-earth:latest ./earth
kubectl rollout restart deployment/earth -n earth
kubectl rollout status deployment/earth -n earth
```

The other services keep running.

## Clean up

```bash
kubectl delete namespace sun earth moon mars jupiter frontend
```
