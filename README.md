# GoZivora demo: the full stack, running

One push to GitHub builds everything, and your Azure server runs it behind Cloudflare.

```
git push -> GitHub Actions -> GHCR (public images) -> Coolify on Azure -> Cloudflare -> users
```

| Address | What it is | Login |
|---|---|---|
| https://gozivora-demo.com | Customer app (server-rendered) | `sara` |
| https://seller.gozivora-demo.com | Partner app (server-rendered) | `pizza` |
| https://rider.gozivora-demo.com | Rider app (installable) | `rider1` |
| https://admin.gozivora-demo.com | Admin app | `admin1` |
| https://api.gozivora-demo.com | Spring Boot API | |
| https://auth.gozivora-demo.com | Keycloak | `admin` |
| https://files.gozivora-demo.com | S3 files (SeaweedFS) | |
| https://grafana.gozivora-demo.com | Monitoring | `admin` |
| https://mailpit.gozivora-demo.com | Inbox that catches all demo e-mail | `admin` |

PostgreSQL, Redis, Photon, GraphHopper and Prometheus have no public address.

Do the steps in this order. Replace `YOUR_GITHUB_NAME` everywhere.

---

## Step 0. Test everything on your PC

You need [Docker Desktop](https://www.docker.com/products/docker-desktop/), running, with about 8 GB of memory and 25 GB of free disk.
In PowerShell, in this folder:

```powershell
docker compose -f compose.yaml -f compose.local.yaml --env-file local.env up -d --build
```

Check that everything runs. `gz-s3-init` is a one-time job, so "Exited (0)" is correct for it:

```powershell
docker compose -f compose.yaml -f compose.local.yaml --env-file local.env ps -a
```

| Open | Login |
|---|---|
| http://localhost:4200 customer | `sara` / `Demo-local-123` |
| http://localhost:4201 rider | `rider1` / `Demo-local-123` |
| http://localhost:4202 seller | `pizza` / `Demo-local-123` |
| http://localhost:4203 admin | `admin1` / `Demo-local-123` |
| http://localhost:8080/api/public/stores | |
| http://localhost:8081 Keycloak | `admin` / `local-admin` |
| http://localhost:3000 Grafana | `admin` / `local-admin` |
| http://localhost:8025 Mailpit | `admin` / `local-admin` |

Use a private window for each user. Follow step 9 with these addresses.

See the log of one service, for example the API:

```powershell
docker compose -f compose.yaml -f compose.local.yaml --env-file local.env logs gz-api --tail 50
```

Stop it. Add `-v` at the end to also delete the local test data:

```powershell
docker compose -f compose.yaml -f compose.local.yaml --env-file local.env down
```

## Step 1. Push the code to GitHub

1. On GitHub, create a new **public** repository named `gozivora-demo`. Leave it empty.
2. On your PC, in this folder:

```bash
git init -b main
git add .
git commit -m "First version"
git remote add origin https://github.com/YOUR_GITHUB_NAME/gozivora-demo.git
git push -u origin main
```

GitHub warns that `all-cities.osm.pbf` is larger than 50 MB. That is only a warning; the limit is 100 MB.

3. Open the **Actions** tab and wait until the run is green. The first run builds all 13 images.
   The `deploy` job only prints a notice for now, because Coolify does not exist yet.

## Step 2. Make the images public

1. GitHub > your profile picture > **Your profile** > **Packages** > `gozivora-demo`.
2. **Package settings** > **Danger Zone** > **Change visibility** > **Public**.

You do this once. All images are tags of this one package.

## Step 3. Prepare the Azure server

1. In the Azure portal, open `gozivora-vps`. If the **Start** button is active, the server is off: press it.
   Then check that the public IP is still `51.103.16.132`. If it changed, use the new one below.
2. **Disks > OS disk**: 64 GB is comfortable. To enlarge it, stop the server first.
3. Open the web ports. In **Cloud Shell** (the `>_` icon at the top):

```bash
az vm open-port -g gozivora-vps_group -n gozivora-vps --port 80,443 --priority 1010
```

Do not open port 8000. Step 6 reaches Coolify through SSH instead.

## Step 4. Move the domain to Cloudflare

1. Cloudflare > **Add a domain** > `gozivora-demo.com` > **Free** plan.
2. Cloudflare copies your existing DNS records. **Check that the MX and TXT records from OVH are in the list.**
   Without them your OVH e-mail stops working. If one is missing, copy it from OVH > **DNS zone**.
3. OVH > **Web Cloud > Domain names > gozivora-demo.com**: if **DNSSEC** is on, turn it off and wait until it is off.
4. OVH > **DNS servers** > **Modify**: replace the OVH servers with the two that Cloudflare shows you.
5. Wait until Cloudflare shows the domain as **Active**. This can take from minutes up to a day.
6. Cloudflare > your profile > **API Tokens** > **Create Token** > **Custom token** with these permissions,
   limited to the zone `gozivora-demo.com`:

| | | |
|---|---|---|
| Zone | Zone | Read |
| Zone | DNS | Edit |
| Zone | Zone Settings | Edit |
| Zone | Cache Rules | Edit |
| Zone | SSL and Certificates | Edit |

## Step 5. Install Coolify and configure Cloudflare

Connect to the server (`azureuser` is the Azure default, use the name you chose):

```bash
ssh azureuser@51.103.16.132
```

On the server:

```bash
git clone https://github.com/YOUR_GITHUB_NAME/gozivora-demo.git
cd gozivora-demo

# Installs Coolify and prints your Coolify login. Save it.
# If Coolify is already there, it is kept: use your existing login.
sudo bash scripts/1-server.sh you@example.com

# DNS records, HTTPS certificate, SSL "Full (strict)" and cache rules
sudo CF_API_TOKEN=your_cloudflare_token bash scripts/2-cloudflare.sh gozivora-demo.com 51.103.16.132
```

The second script replaces the A, AAAA and CNAME records of the names in the table above, and all existing Cache Rules of this domain.

## Step 6. Connect Coolify

1. On your **PC**, open a second terminal and keep it open:

```bash
ssh -L 8000:localhost:8000 azureuser@51.103.16.132
```

2. Open http://localhost:8000 and sign in with the login from step 5.
3. **Servers > localhost > Proxy**: it must be running. If not, press **Start Proxy**.
4. **Settings**: set the instance URL to `https://coolify.gozivora-demo.com` and save.
5. **Settings > Advanced**: turn on **API Access**.
6. **Keys & Tokens > API Tokens**: create two tokens:
   - `setup` with the permissions **read**, **write** and **deploy**
   - `github` with only **deploy**

## Step 7. Deploy everything

On the server, in the `gozivora-demo` folder:

```bash
sudo COOLIFY_TOKEN=your_setup_token bash scripts/3-coolify.sh YOUR_GITHUB_NAME/gozivora-demo gozivora-demo.com
```

It creates all passwords in `.env`, creates the project in Coolify with every domain, and starts the deployment.
The first start needs a few minutes, because the server downloads all the images.

Then test it:

```bash
bash scripts/4-check.sh gozivora-demo.com
```

To see your passwords (`DEMO_USERS_PASSWORD` is for sara, pizza, rider1 and admin1):

```bash
sudo cat .env
```

Delete the `setup` token in Coolify when everything works.

## Step 8. Turn on automatic deployment

In GitHub > your repository > **Settings > Secrets and variables > Actions**, add the three secrets that the script printed:

| Secret | Value |
|---|---|
| `COOLIFY_URL` | `https://coolify.gozivora-demo.com` |
| `COOLIFY_APP_UUID` | printed by the script |
| `COOLIFY_TOKEN` | the `github` token |

Test it: change the title in `web/apps/customer/src/app/home.ts`, commit and push.
Only the customer image is rebuilt, and the new title appears by itself. Cloudflare may show the old page for about a minute.

## Step 9. Try the whole flow

1. **Customer** (`sara`): choose *Margherita*, find an address in Casablanca, press **Deliver here**. Keep this page open.
2. **Seller** (`pizza`), in a private window: press **Accept order**. The customer page changes by itself.
3. **Rider** (`rider1`), on your phone: **Pick up**, then **Share my location**, then **Deliver with photo**.
4. **Customer**: the position moves live, and the delivery photo opens.
5. **Grafana**: open the *GoZivora* dashboard and watch requests, cache hits and database connections.

---

## Where things are

| Folder | Content |
|---|---|
| `web/` | Nx workspace: `customer`, `seller` (SSR), `rider`, `admin` (static), and `libs/shared` |
| `api/` | Spring Boot: orders, Redis cache, live tracking, S3 photos, maps, login checks |
| `infra/` | Images for PostgreSQL, Keycloak, SeaweedFS, Photon, GraphHopper, Prometheus, Grafana |
| `compose.yaml` | The whole production stack for Coolify |
| `compose.local.yaml`, `local.env` | The same stack on your PC |
| `.github/workflows/deploy.yml` | Builds only what changed, pushes to GHCR, tells Coolify to deploy |
| `scripts/` | Server, Cloudflare and Coolify setup |

## If something does not work

| What you see | What to do |
|---|---|
| Cloudflare error 521 or 522 | The server is off, or ports 80 and 443 are closed in Azure |
| Cloudflare error 526 | Run `2-cloudflare.sh` again, then restart the proxy in Coolify |
| "no available server" or 503 | That container is still starting. Look at its log in Coolify |
| `Cannot download ghcr.io/...` | The package is still private (step 2) or the build is not finished |
| "Invalid redirect uri" at sign-in | Keycloak was first started with another domain. See the next section |
| Address search says it is starting | Photon needs 1 to 2 minutes after a deployment |

**Keycloak settings are imported only on the first start.** Changing `DOMAIN`, `DEMO_USERS_PASSWORD` or `SMTP_*` later has no effect
on an existing realm: change it in the Keycloak admin console instead.

**Old version back:** every image also exists as `<name>-<commit id>`. The simplest way back is `git revert` and push.

**Backups:** `gz-backup` saves both databases every day in the `pg_backups` volume and keeps 7 days.
They are on the same disk, so also copy them somewhere else.

## Before real customers use it

- Delete the demo users in Keycloak, and create your own admin instead of the temporary `admin`.
- Set real SMTP values, so customers receive e-mail. Until then every message goes to Mailpit.
- In Azure, allow SSH (port 22) only from your own IP address.
- Replace `ddl-auto: update` with Flyway migrations.
- The seller and rider apps show all orders. Limit them to their own stores and deliveries.
