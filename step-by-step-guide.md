# BIDW MCP Servers — Step-by-Step Deployment Guide

**Ticket:** Meghana Sharma — MCP servers for Claude Connect (ADF + Power BI)
**Your role:** Deploy this into the existing `azure-service-catalog` repo

---

## PHASE 1: Gather Information You Need

Before touching any code, collect these four values. You will paste them into a file later.

### Step 1 — Get the Subscription GUID

1. Open your terminal (PowerShell, Git Bash, or VS Code terminal)
2. Type this and press Enter:

```
az account show --subscription "alcgl-dev-bidw" --query id -o tsv
```

3. It will print something like: `a1b2c3d4-e5f6-7890-abcd-ef1234567890`
4. Copy that value — this is your **Subscription GUID**
5. Paste it somewhere safe (Notepad, sticky note, whatever)

> **If you get an error:** You may not be logged in. Run `az login` first, follow the browser prompt, then try again.

### Step 2 — Get the DEV ACR Name and Resource Group

You need to know which Azure Container Registry the existing pipeline pushes images to. Two ways to find this:

**Option A — Ask your colleague (fastest):**
Ask the person who built the `azure-mcp-server` pipeline: "What is the DEV ACR name and its resource group?" They set it up as `DEV_ACR_NAME` and `DEV_ACR_RESOURCE_GROUP` in the pipeline variables.

**Option B — Look it up yourself:**

```
az acr list --query "[].{Name:name, ResourceGroup:resourceGroup, LoginServer:loginServer}" -o table
```

This prints a table of all container registries you have access to. Find the one used for MCP images (the name likely contains "dev" or "ciops" or "alcgl"). Write down:
- **ACR Name** (the short name, e.g. `devciopsacr`)
- **ACR Resource Group** (e.g. `rg-dev-ciops`)

---

## PHASE 2: Clone the Catalog Repo

### Step 3 — Clone `azure-service-catalog`

1. Open your terminal
2. Navigate to wherever you keep your repos:

```
cd C:\Users\YourName\repos
```

3. Clone the catalog repo:

```
git clone https://github.com/Alcority/azure-service-catalog.git
```

4. Go into the repo:

```
cd azure-service-catalog
```

### Step 4 — Create a new branch

Pick a branch name that describes what you are doing:

```
git checkout -b feature/bidw-mcp-servers
```

---

## PHASE 3: Create the Workload Directory

### Step 5 — Create the folder

You need to create a new folder for this workload. Navigate to the right spot:

**On Windows (PowerShell):**
```
mkdir tenants\prd-alcgl\ciops\azure-mcp-bidw-dev
```

**On Mac/Linux/Git Bash:**
```
mkdir -p tenants/prd-alcgl/ciops/azure-mcp-bidw-dev
```

### Step 6 — Copy the Terraform files into the folder

Take the four Terraform files I gave you (`main.tf`, `variables.tf`, `outputs.tf`, `terraform.tfvars`) and copy them into:

```
azure-service-catalog/tenants/prd-alcgl/ciops/azure-mcp-bidw-dev/
```

**How to copy them:**
- If you downloaded the files from this chat, just drag and drop them into that folder using File Explorer / Finder
- Or copy via terminal:

```
copy C:\Users\YourName\Downloads\main.tf tenants\prd-alcgl\ciops\azure-mcp-bidw-dev\
copy C:\Users\YourName\Downloads\variables.tf tenants\prd-alcgl\ciops\azure-mcp-bidw-dev\
copy C:\Users\YourName\Downloads\outputs.tf tenants\prd-alcgl\ciops\azure-mcp-bidw-dev\
copy C:\Users\YourName\Downloads\terraform.tfvars tenants\prd-alcgl\ciops\azure-mcp-bidw-dev\
```

### Step 7 — Verify your folder looks right

```
ls tenants/prd-alcgl/ciops/azure-mcp-bidw-dev/
```

You should see exactly four files:
```
main.tf
outputs.tf
terraform.tfvars
variables.tf
```

---

## PHASE 4: Fill in the Placeholders

### Step 8 — Edit terraform.tfvars

Open `tenants/prd-alcgl/ciops/azure-mcp-bidw-dev/terraform.tfvars` in VS Code, Notepad++, or any text editor.

Find and replace these three placeholder values:

| Find this text | Replace with |
|---|---|
| `REPLACE_WITH_ALCGL_DEV_BIDW_SUBSCRIPTION_GUID` | The Subscription GUID from Step 1 |
| `REPLACE_WITH_DEV_ACR_NAME` | The ACR Name from Step 2 |
| `REPLACE_WITH_DEV_ACR_RG` | The ACR Resource Group from Step 2 |

**Example — before:**
```
subscription_id = "REPLACE_WITH_ALCGL_DEV_BIDW_SUBSCRIPTION_GUID"
acr_name                = "REPLACE_WITH_DEV_ACR_NAME"
acr_resource_group_name = "REPLACE_WITH_DEV_ACR_RG"
```

**Example — after:**
```
subscription_id = "a1b2c3d4-e5f6-7890-abcd-ef1234567890"
acr_name                = "devciopsacr"
acr_resource_group_name = "rg-dev-ciops"
```

Save the file.

---

## PHASE 5: Build the Container Images

The existing pipeline builds `azure-mcp-proxy` and `azure-mcp-refresher`, but the BIDW ticket needs two **different** images. You need to build them once manually.

### Step 9 — Log into the ACR

```
az acr login --name <YOUR_ACR_NAME>
```

Replace `<YOUR_ACR_NAME>` with the ACR name from Step 2. Example:

```
az acr login --name devciopsacr
```

You should see: `Login Succeeded`

### Step 10 — Build the ADF MCP server image

Run these commands one at a time, pressing Enter after each:

```
git clone https://github.com/microsoft/DataFactory.MCP.git
```

```
cd DataFactory.MCP
```

```
az acr build --registry <YOUR_ACR_NAME> --image datafactory-mcp:0.24.0-beta .
```

> **Important:** Don't forget the `.` (dot) at the end — it tells the build command where the code is.

Wait for it to finish. You will see a lot of build output scrolling by. At the end it should say something like `Run ID: xxx was successful`.

```
cd ..
```

### Step 11 — Build the Power BI MCP server image

```
git clone https://github.com/microsoft/powerbi-modeling-mcp.git
```

```
cd powerbi-modeling-mcp
```

```
az acr build --registry <YOUR_ACR_NAME> --image powerbi-modeling-mcp:0.5.0-beta.12 .
```

Wait for it to finish. Same success message as above.

```
cd ..
```

### Step 12 — Verify both images are in the registry

```
az acr repository list --name <YOUR_ACR_NAME> -o table
```

You should see `datafactory-mcp` and `powerbi-modeling-mcp` in the list.

---

## PHASE 6: Push Your Code and Open a PR

### Step 13 — Stage your files

Go back to the catalog repo directory:

```
cd azure-service-catalog
```

Check what changed:

```
git status
```

You should see your new folder and four files listed in red (untracked). Add them:

```
git add tenants/prd-alcgl/ciops/azure-mcp-bidw-dev/
```

### Step 14 — Commit

```
git commit -m "feat: add BIDW MCP servers for Claude Connect (ADF + Power BI)"
```

### Step 15 — Push

```
git push origin feature/bidw-mcp-servers
```

> **If you get a permission error:** You may need to be added as a contributor on the `azure-service-catalog` repo. Ask your colleague who owns it.

### Step 16 — Open a Pull Request

1. Go to `https://github.com/Alcority/azure-service-catalog` in your browser
2. You should see a yellow banner: "feature/bidw-mcp-servers had recent pushes — Compare & pull request"
3. Click **Compare & pull request**
4. Title: `feat: add BIDW MCP servers for Claude Connect (ADF + Power BI)`
5. Description — paste this:

```
Ticket: Meghana Sharma — BIDW team MCP server request

Adds two MCP servers for Claude Connect:
- Microsoft.DataFactory.MCP (0.24.0-beta) → targeting dev-ingrs-eus1-adf
- powerbi-modeling-mcp (0.5.0-beta.12) → Power BI semantic models

Workload path: tenants/prd-alcgl/ciops/azure-mcp-bidw-dev/
Images built to ACR: datafactory-mcp:0.24.0-beta, powerbi-modeling-mcp:0.5.0-beta.12
```

6. Click **Create pull request**

---

## PHASE 7: What Happens Next

### Step 17 — TFC applies automatically

Once someone approves and merges your PR, Terraform Cloud (TFC) picks up the change and runs `terraform plan` then `terraform apply`. This creates:

- A new resource group (`dev-bidw-mcp-rg`)
- A managed identity with ADF access
- A Container App Environment
- Two Container Apps (one for ADF, one for Power BI)

You can watch the TFC run in the Terraform Cloud dashboard.

### Step 18 — Get the MCP endpoint URLs

After TFC finishes successfully, the outputs will show:

- `adf_mcp_fqdn` — the URL for the ADF MCP server
- `pbi_mcp_fqdn` — the URL for the Power BI MCP server
- `claude_mcp_config` — the JSON snippet to give to the BIDW team

### Step 19 — Update the ticket

Reply to Meghana's ticket with the MCP endpoint URLs and the Claude config snippet. Let her know:
- The servers are deployed
- Version upgrades can be done by updating `terraform.tfvars` via PR (no AI/Platform team ticket needed)

---

## Quick Reference — Common Errors

| Error | What it means | Fix |
|---|---|---|
| `az: command not found` | Azure CLI is not installed | Install from https://aka.ms/installazurecli |
| `az login` — no subscriptions | You are not logged into the right tenant | Run `az login --tenant <your-tenant-id>` |
| `az acr login` — 401 Unauthorized | You don't have ACR permissions | Ask your colleague to grant you `AcrPush` on the registry |
| `git push` — permission denied | No write access to the catalog repo | Ask to be added as a contributor |
| `az acr build` — Dockerfile not found | You are in the wrong directory | Make sure you `cd` into the cloned repo before running the build |
| TFC plan fails — provider auth | TFC workspace doesn't have Azure credentials | The workspace needs a service principal or OIDC identity configured |

---

## Folder Structure — What You Are Building

```
azure-service-catalog/
└── tenants/
    └── prd-alcgl/
        └── ciops/
            ├── azure-mcp-dev/            ← existing (proxy + refresher, dev)
            ├── azure-mcp/                ← existing (proxy + refresher, prd)
            └── azure-mcp-bidw-dev/       ← YOU ARE ADDING THIS
                ├── main.tf               ← infrastructure definition
                ├── variables.tf          ← variable declarations
                ├── outputs.tf            ← what to output after deploy
                └── terraform.tfvars      ← your specific values
```
