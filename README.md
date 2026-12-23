# Solar System GitOps Lab

A lightweight microservices Solar System for learning **Argo CD**, **GitHub Actions**, and **GitOps** on Minikube.

Each celestial body is its own service. The frontend loads those services and draws one shared sky.

## Architecture

```text
Browser
  └── frontend (galaxy UI + reverse proxy)
        ├── /sun/      → sun service
        ├── /earth/    → earth service
        ├── /moon/     → moon service
        ├── /mars/     → mars service
        └── /jupiter/  → jupiter service
```

- Earth, Mars, and Jupiter orbit the Sun.
- The Moon orbits Earth.
- Color, size, and rotation speed live in each service `style.css`.

## Folder structure

```text
solar-system/
├── frontend/
├── sun/
├── earth/
│   ├── index.html
│   ├── style.css
│   ├── script.js
│   ├── Dockerfile
│   └── kubernetes/
│       ├── namespace.yaml
│       ├── deployment.yaml
│       └── service.yaml
├── moon/
├── mars/
├── jupiter/
├── argocd/
└── .github/workflows/
```

Sun, Moon, Mars, Jupiter, and frontend follow the same layout as Earth.

## Customize a planet

Edit only that service CSS, for example `earth/style.css`:

```css
.earth {
  background-color: blue;
  width: 40px;
  height: 40px;
  border-radius: 50%;
}

.earth-orbit {
  animation: orbit 10s linear infinite;
}
```

Change `background-color`, `width` / `height`, or the orbit `animation` duration. No ConfigMaps or environment variables are required.

## Local preview with Docker Compose

```bash
cd solar-system
docker compose up --build
```

Open [http://localhost:8080](http://localhost:8080).

## Local Minikube deploy

This path builds images into Minikube and applies the manifests directly. Use it to see the app before GitHub and Argo CD are connected.

```bash
minikube start
./scripts/deploy-local.sh
minikube service frontend -n frontend
```

The frontend Service is a NodePort on `30080`.

## GitOps workflow

GitHub Actions builds images. Argo CD deploys them.

```text
Modify earth/style.css
        ↓
GitHub push
        ↓
GitHub Actions builds and pushes only the Earth image
        ↓
GitHub Actions commits the new image tag to earth/kubernetes/deployment.yaml
        ↓
Argo CD detects the Git change and syncs
        ↓
Kubernetes performs a rolling update of the Earth Deployment
```

A CSS change rebuilds **only** that microservice. Other planets keep running.

### 1. Push this project to GitHub

Use `solar-system/` as the repository root so the workflow paths match.

```bash
cd solar-system
git init
git add .
git commit -m "Add solar system GitOps lab"
git branch -M main
git remote add origin https://github.com/aaqibShaikh199/argocd-learning.git
git push -u origin main
```

In the GitHub repository:

1. Open **Settings → Actions → General**.
2. Set **Workflow permissions** to **Read and write**.
3. Allow GitHub Actions to create and approve pull requests if that option is shown.

After the first image push, open each GHCR package and set visibility to **Public**, or Minikube cannot pull it.

### 2. Point Argo CD at your repository

The Argo CD manifests already point at `https://github.com/aaqibShaikh199/argocd-learning.git`.

If the repository URL ever changes:

```bash
./scripts/set-repo-url.sh https://github.com/<owner>/<repo>.git
git add argocd
git commit -m "Set Argo CD repository URL"
git push
```

### 3. Install Argo CD and create the apps

```bash
kubectl create namespace argocd
kubectl apply --server-side --force-conflicts -n argocd \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl wait --for=condition=available deployment/argocd-server -n argocd --timeout=180s
kubectl apply -f argocd/app-of-apps.yaml
```

Argo CD UI:

```bash
kubectl port-forward svc/argocd-server -n argocd 8081:443
```

Username: `admin`

```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d
echo
```

### 4. Practice a rolling update

1. Change Earth from blue to green in `earth/style.css`.
2. Commit and push to `main`.
3. Watch GitHub Actions build only `solar-system-earth`.
4. Confirm the workflow committed a new image tag in `earth/kubernetes/deployment.yaml`.
5. Watch Argo CD sync the `earth` Application.
6. Watch the rollout:

```bash
kubectl rollout status deployment/earth -n earth
kubectl get pods -n earth -w
```

Refresh the Solar System page. Earth should be green. The other bodies should be unchanged.

## What each tool owns

| Tool | Responsibility |
| --- | --- |
| GitHub Actions | Detect changed services, build images, push to GHCR, commit image tags |
| Git | Source of truth for application code and Kubernetes manifests |
| Argo CD | Watch Git and sync manifests into Minikube |
| Kubernetes | Run each microservice and perform rolling updates |

## Useful commands

```bash
kubectl get applications -n argocd
kubectl get pods -A
kubectl get svc -n frontend
argocd app list
```
