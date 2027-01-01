# HelpLink: deployment and lab demo guide

## 1. What the project does

```
git push ──> Jenkins CI (Jenkinsfile) ──> Docker Hub images
                                              │
              ┌───────────────────────────────┴──────────────┐
              ▼                                              ▼
   Jenkins CD (Jenkinsfile.cd)                     terraform/local
   deploys over SSH to the Azure VM                deploys to the lab computer
   http://<VM-IP>:8081                             http://localhost:8081
              ▲
   terraform/helplink-infra
   manages the VM, network and firewall
```

Each deployment runs three containers: `frontend` (Nginx + React), `backend` (Node.js) and `mysql`.

Part 2 needs no Azure account, so it is the safest thing to show. Part 3 shows the cloud deployment.

## 2. Run it on the lab computer with Terraform

### Before the evaluation day

Install these on the lab computer, or ask the lab administrator if you cannot install software:

- [Docker Desktop](https://www.docker.com/products/docker-desktop/)
- [Git](https://git-scm.com/downloads)
- [Terraform](https://developer.hashicorp.com/terraform/install)

On Windows, Git and Terraform can be installed from PowerShell. Open a new PowerShell window afterwards.

```powershell
winget install Git.Git
```

```powershell
winget install Hashicorp.Terraform
```

Do one full run in advance. It downloads the images, so the real demo is faster.

### Steps

1. Start Docker Desktop and wait until it says the engine is running. Then check both tools:

   ```bash
   docker info
   ```

   ```bash
   terraform version
   ```

2. Get the project:

   ```bash
   git clone https://github.com/engzahraf/Helplink.git
   ```

   ```bash
   cd Helplink/terraform/local
   ```

3. Download the Terraform providers:

   ```bash
   terraform init
   ```

4. Preview what will be created:

   ```bash
   terraform plan
   ```

5. Deploy. Type `yes` when asked:

   ```bash
   terraform apply
   ```

6. Open <http://localhost:8081>.

If port 8081 is in use, choose another:

```bash
terraform apply -var="app_port=8090"
```

To remove everything after the demo, **including the demo database**:

```bash
terraform destroy
```

## 3. Deploy to the Azure VM

### 3.1 Infrastructure with Terraform

`terraform/helplink-infra` manages the VM the team already created. The `import` blocks bring those existing resources under Terraform; they do not create a second VM.
This version adds a firewall rule for port 8081. Without it the site cannot be reached from outside the VM.

Use an Azure account with access to the `rg-helplink` resource group, and install the [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli).

1. Sign in, and select the subscription that contains `rg-helplink`:

   ```bash
   az login
   ```

   ```bash
   az account set --subscription "<subscription-id>"
   ```

2. Tell Terraform which subscription to use. PowerShell:

   ```powershell
   $env:ARM_SUBSCRIPTION_ID = az account show --query id -o tsv
   ```

   Linux, macOS or Git Bash:

   ```bash
   export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
   ```

3. From the repository root:

   ```bash
   cd terraform/helplink-infra
   ```

   ```bash
   terraform init
   ```

   ```bash
   terraform plan
   ```

   **Read the plan before applying.** Expect imports (if this computer has no state file) and a change to `vm_nsg` that adds `HelpLink-Web`.
   If it says anything will be **destroyed** or **replaced**, stop and do not apply.

4. Apply, then note `vm_public_ip`:

   ```bash
   terraform apply
   ```

5. If the VM is stopped, start it:

   ```bash
   az vm start --resource-group rg-helplink --name DevOps-VM
   ```

The state file (`terraform.tfstate`) stays on the computer that ran `apply` and is not in Git. Use one computer for this part.

### 3.2 Prepare the VM (once)

Connect with the VM's private key:

```bash
ssh -i <private-key.pem> azureuser@<VM-IP>
```

Install Docker if `docker compose version` does not work:

```bash
curl -fsSL https://get.docker.com | sudo sh
```

Let `azureuser` run Docker, then log out and in again:

```bash
sudo usermod -aG docker azureuser
```

### 3.3 Jenkins setup (once)

The Jenkins machine must be Linux with `docker`, `ssh` and `scp`. It needs the Pipeline, Git, Credentials Binding, SSH Credentials and Timestamper plugins.

Under **Manage Jenkins > Credentials**, add:

| ID | Kind | Value |
| --- | --- | --- |
| `docker-hub-cred` | Username with password | Docker Hub username and access token |
| `helplink-deploy-ssh` | SSH username with private key | `azureuser` and the VM's private key |
| `helplink-deploy-env` | Secret file | The file below |

Secret file contents, with your own values:

```env
DB_HOST=mysql
DB_PORT=3306
DB_USER=root
DB_PASSWORD=<a long random password>
DB_NAME=helplink_db
JWT_SECRET=<a long random string>
FRONTEND_URL=http://<VM-IP>:8081
PORT=5000
```

Keep `DB_USER=root`; it is the only account the MySQL container creates. MySQL only reads `DB_PASSWORD` the first time it starts, so changing it later breaks the login to an existing database.

Create two **Pipeline** jobs, both using *Pipeline script from SCM* with this repository and branch `*/main`:

| Job | Script Path |
| --- | --- |
| `helplink-ci` | `Jenkinsfile` |
| `helplink-cd` | `Jenkinsfile.cd` |

To make CD run automatically after CI:

1. **Manage Jenkins > System > Global properties > Environment variables**: add `HELPLINK_DEPLOY_HOST` with the VM's IP.
2. In `helplink-cd`, tick **Build after other projects are built**, enter `helplink-ci`, and choose *Trigger only if build is stable*.

### 3.4 Deploy

1. Run `helplink-ci`. It builds and pushes the images.
2. `helplink-cd` starts by itself. To run it by hand, choose **Build with Parameters** and enter the VM's IP. (Jenkins only shows the parameter after the job's first run.)
3. The log should end with `HelpLink frontend, backend, and MySQL are healthy.`
4. Open `http://<VM-IP>:8081`.

## 4. Demo script for the lecturer

1. Show the GitHub repository: `Jenkinsfile`, `Jenkinsfile.cd`, `terraform/`.
2. Show Jenkins: a successful `helplink-ci` run, then `helplink-cd`.
3. Show the images on Docker Hub under `fatheehazeenath`.
4. In `terraform/local`, run `terraform plan` and `terraform apply`, and explain the plan.
5. Show what Terraform manages and what is running:

   ```bash
   terraform state list
   ```

   ```bash
   docker ps
   ```

6. Open the site. Register a student and submit a request.
7. Sign out and sign in as admin (`administrative` / `123@123`). Reply and change the status.
8. Sign back in as the student and show the notification.
9. Show self-correction. Delete a container, then let Terraform restore it:

   ```bash
   docker rm -f helplink-tf-frontend
   ```

   ```bash
   terraform apply
   ```

10. Open the Azure address to show the same images running in the cloud.

## 5. How this matches the Terraform tutorials

| Tutorial topic | Where it is in this project |
| --- | --- |
| Providers and `terraform init` | `terraform/local/versions.tf` |
| Build, change and destroy infrastructure | `terraform/local/main.tf` and Part 2 |
| Input variables | `terraform/local/variables.tf` |
| Outputs | `outputs.tf` in both folders |
| Resource dependencies, `for_each`, data sources | `terraform/local/main.tf` |
| Import existing infrastructure | `terraform/helplink-infra/imports.tf` |
| `prevent_destroy` lifecycle rule | `terraform/helplink-infra/generated.tf` |
| Automated format and validation checks | `.github/workflows/terraform.yml` |

## 6. Questions you may be asked

- **CI versus CD?** CI builds the code into images and pushes them. CD puts those images on a server and checks that they work.
- **Why Terraform when Jenkins already deploys?** Terraform describes the infrastructure (VM, network, firewall). Jenkins runs the steps that release the application onto it. `terraform/local` uses Terraform for the containers too, so no Jenkins server is needed on the lab computer.
- **What is the state file?** Terraform's record of what it manages. It can contain secrets, so Git ignores it.
- **What does `plan` do?** It compares the code, the state and the real resources, and lists the changes without making them.
- **How are passwords handled?** Jenkins keeps them in its credential store. `terraform/local` generates random ones.
- **How do you know a deployment worked?** The pipeline waits for the containers, then calls health checks on the frontend and backend. Any failure fails the build.
- **What would you improve?** Shared remote state, versioned image tags instead of `latest` so rollback is easy, HTTPS, automated application tests, and SSH restricted to known addresses.

## 7. Troubleshooting

| Problem | Fix |
| --- | --- |
| `Cannot connect to the Docker daemon` or a `docker_engine` pipe error | Start Docker Desktop and wait for it to finish loading |
| `port is already allocated` | Use `-var="app_port=8090"` |
| `container name ... is already in use` | An earlier run was not destroyed. Run `docker rm -f helplink-tf-frontend helplink-tf-backend helplink-tf-mysql`, then apply again |
| Site opens but login fails | Wait a few seconds, then check `docker logs helplink-tf-backend` |
| Jenkins: `Permission denied (publickey)` | Check `helplink-deploy-ssh`: username `azureuser` and the matching private key |
| Jenkins: `permission denied ... docker.sock` | Repeat the `usermod` command in 3.2, then log out and in |
| CD is green but the browser cannot connect | Port 8081 is closed. Complete 3.1 |
| Azure `subscription_id` error | Set `ARM_SUBSCRIPTION_ID` as in 3.1 |

## 8. Security

The admin password `123@123` is public in this repository. Change it on the Azure site before sharing that address. There is no password form in the website yet, so use the API from Linux, macOS or Git Bash.

Sign in and copy the `token` value from the reply:

```bash
curl -s -H "Content-Type: application/json" -d '{"identifier":"administrative","password":"123@123"}' http://<VM-IP>:8081/api/auth/login
```

Then set the new password:

```bash
curl -s -X PUT -H "Content-Type: application/json" -H "Authorization: Bearer <token>" -d '{"currentPassword":"123@123","newPassword":"<new>","confirmPassword":"<new>"}' http://<VM-IP>:8081/api/users/change-password
```

The site uses plain HTTP, so do not enter real passwords or personal data in the demo.
