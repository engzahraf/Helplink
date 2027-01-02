# HelpLink

HelpLink is a student support request portal. Students can register, submit requests, follow request progress, manage their profile, and receive notifications. Administrators can review requests, reply to students, and update request status.

## Technology

- Frontend: React, TypeScript, and Vite
- Backend: Node.js, Express, and MySQL
- Deployment: Docker Compose, with Nginx serving the frontend and proxying API requests

## Run with Docker

Docker Compose runs the full stack (`frontend`, `backend`, and `mysql` 8.0) without requiring a separate MySQL installation on the host. On a fresh volume, MySQL automatically creates the `helplink_db` tables from `backend/database/schema.sql`, and the backend waits until MySQL passes its healthcheck.

1. Copy `backend/.env.example` to `backend/.env`. It is already configured for the Docker `mysql` service:

   ```env
   DB_HOST=mysql
   DB_PORT=3306
   DB_USER=root
   DB_PASSWORD=19965
   DB_NAME=helplink_db
   ```

   See [backend setup](backend/README.md#environment-variables) for the remaining variables (`JWT_SECRET`, `PORT`, `FRONTEND_URL`).

2. From the project root, build and start all services:

   ```sh
   docker compose up -d --build
   ```

3. (Optional) Seed the default admin account (`administrative` / `123@123`):

   ```sh
   docker compose exec backend node database/seed.js
   ```

4. Open [http://localhost:5173](http://localhost:5173).

If an existing `helplink_mysql_data` volume was initialized without the schema tables, recreate the stack with a clean volume (this removes existing database data):

```sh
docker compose down -v
docker compose up -d --build
```

The frontend and backend images can also be built and run independently:

```sh
docker build -t helplink-frontend:latest ./Frontend
docker run -d --name helplink-frontend -p 8080:80 helplink-frontend:latest
```

```sh
docker build -t helplink-backend:latest ./backend
docker run -d --name helplink-backend --env-file ./backend/.env -p 5000:5000 helplink-backend:latest
```

## CI/CD and deployment

| Part | File |
| --- | --- |
| CI: build and push images to Docker Hub | `Jenkinsfile` |
| CD: deploy to the Azure VM | `Jenkinsfile.cd` |
| Jenkins server, credentials and jobs as code | `jenkins/` |
| Build and publish images to GHCR | `.github/workflows/cd.yml` |
| Terraform format and validation checks | `.github/workflows/terraform.yml` |
| Infrastructure: Azure VM and network | `terraform/helplink-infra` |
| Deployment to a lab computer with Terraform | `terraform/local` |

Follow the [step-by-step deployment and demo guide](docs/DEPLOYMENT.md).

## Run locally

Start the backend first, with MySQL running and `backend/.env` configured:

```sh
cd backend
npm install
npm run dev
```

In a second terminal, start the frontend:

```sh
cd Frontend
npm install
npm run dev
```

Open [http://localhost:5173](http://localhost:5173). Vite proxies `/api` calls to the backend at `http://localhost:5000` during local development.

## Main routes

- `/` — sign in
- `/register` — create a student account
- `/student-dashboard` — student workspace
- `/submit-request` and `/my-requests` — create and track requests
- `/profile` and `/notifications` — account details and updates
- `/admin-dashboard` — admin request queue and replies

API requests require a signed-in user. The backend controls access by role.
