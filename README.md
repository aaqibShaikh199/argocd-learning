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

From the project root, run:

```bash
chmod +x deploy.sh delete.sh
./deploy.sh
```

`deploy.sh` will:

1. Check that Docker, kubectl, and Minikube are installed
2. Start Minikube if it is not already running
3. Build all microservice images inside Minikube
4. Apply the Kubernetes manifests for `sun`, `earth`, `moon`, `mars`, `jupiter`, and `frontend`
5. Wait until every Deployment is ready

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

From the project root, run:

```bash
./delete.sh
```

`delete.sh` will:

1. Delete the `sun`, `earth`, `moon`, `mars`, `jupiter`, and `frontend` namespaces
2. Remove the local Minikube images for those services
