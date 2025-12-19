# Jenkins CI/CD Setup for Electron.js

A portable, self-hosted Jenkins CI/CD solution to replace GitHub Actions for your Electron.js project. This setup mirrors your existing GitHub Actions workflow and can run on developer machines or VMs.

## 🚀 Quick Start (5 Minutes)

### Prerequisites
- Docker Desktop installed ([Download](https://www.docker.com/products/docker-desktop))
- Git repository access

### Start Jenkins Server

**macOS/Linux:**
```bash
chmod +x scripts/run-jenkins.sh
./scripts/run-jenkins.sh
```

**Windows:**
```powershell
.\scripts\run-jenkins.ps1
```

Jenkins will be available at `http://localhost:8080`. Use the initial admin password shown in the terminal to unlock Jenkins.

### Setup Your First Agent

1. **Windows Agent:**
   ```powershell
   .\agents\windows-agent.ps1
   ```

2. **macOS Agent:**
   ```bash
   chmod +x agents/macos-agent.sh
   ./agents/macos-agent.sh
   ```

Follow the interactive prompts to connect your agent to Jenkins.

### Configure Pipeline

1. In Jenkins, go to **New Item** → **Pipeline**
2. Name it (e.g., "electron-build")
3. Under **Pipeline Definition**, select **Pipeline script from SCM**
4. Set **SCM** to **Git**
5. Enter your repository URL
6. Set **Script Path** to `Jenkinsfile`
7. Save and run!

## 💰 Cost Comparison

| Aspect | GitHub Actions | Jenkins (Self-Hosted) |
|--------|---------------|----------------------|
| **Windows Runner** | $0.008/min (~$11.52/day for 24/7) | Free (your hardware) |
| **macOS Runner** | $0.08/min (~$115.20/day for 24/7) | Free (your hardware) |
| **Monthly Cost (2 builds/day)** | ~$50-100 | $0 (electricity only) |
| **Annual Cost** | ~$600-1,200 | $0-50 (VM hosting optional) |
| **Setup Time** | 5 minutes | 15-30 minutes |
| **Maintenance** | None | Minimal |

**Estimated Savings:** $500-1,150/year for typical usage patterns.

## 📐 Architecture

```
┌─────────────────┐
│   GitHub Repo   │
│  (Source Code)  │
└────────┬────────┘
         │ Webhook
         ▼
┌─────────────────┐
│  Jenkins Server │
│  (Docker)       │
│  Port: 8080     │
└────────┬────────┘
         │
    ┌────┴────┐
    │         │
    ▼         ▼
┌────────┐ ┌────────┐
│Windows │ │ macOS  │
│ Agent  │ │ Agent  │
└────────┘ └────────┘
```

## 📋 Step-by-Step Setup Guide

### Phase 1: Jenkins Server Setup

1. **Clone this repository:**
   ```bash
   git clone <your-repo-url>
   cd electron-jenkins-setup
   ```

2. **Start Jenkins:**
   - macOS/Linux: `./scripts/run-jenkins.sh`
   - Windows: `.\scripts\run-jenkins.ps1`

3. **Initial Configuration:**
   - Open `http://localhost:8080`
   - Enter the initial admin password (shown in terminal)
   - Install suggested plugins
   - Create admin user
   - Configure Jenkins URL

4. **Install Required Plugins:**
   - Go to **Manage Jenkins** → **Manage Plugins**
   - Install these plugins (see `plugins.txt` for complete list):
     - GitHub plugin
     - NodeJS plugin
     - Pipeline plugin
     - GitHub Release plugin (optional, for releases)
   - **Note:** The `plugins.txt` file contains a reference list of all recommended plugins

5. **Configure Node.js:**
   - Go to **Manage Jenkins** → **Global Tool Configuration**
   - Under **NodeJS**, click **Add NodeJS**
   - Name: `NodeJS-20`
   - Version: `20.x` (or latest 20.x)
   - Save

### Phase 2: Windows Agent Setup

1. **Run the setup script:**
   ```powershell
   .\agents\windows-agent.ps1
   ```

2. **Create Node in Jenkins:**
   - Go to **Manage Jenkins** → **Manage Nodes** → **New Node**
   - Node name: `windows` (must match Jenkinsfile)
   - Type: **Permanent Agent**
   - Remote root directory: `C:\jenkins-agent` (or your choice)
   - Labels: `windows`
   - Launch method: **Launch agent via Java Web Start**
   - Save

3. **Get Agent Secret:**
   - Click on the new node
   - Copy the **Secret** from the page

4. **Run the agent:**
   - Double-click **Jenkins Agent** shortcut on desktop
   - Or run: `C:\Users\<YourUser>\jenkins-agent\run-agent.ps1`

5. **Verify Connection:**
   - Check node status in Jenkins (should show "Connected")

### Phase 3: macOS Agent Setup

1. **Run the setup script:**
   ```bash
   chmod +x agents/macos-agent.sh
   ./agents/macos-agent.sh
   ```

2. **Create Node in Jenkins:**
   - Go to **Manage Jenkins** → **Manage Nodes** → **New Node**
   - Node name: `macos` (must match Jenkinsfile)
   - Type: **Permanent Agent**
   - Remote root directory: `~/jenkins-agent`
   - Labels: `macos`
   - Launch method: **Launch agent via Java Web Start**
   - Save

3. **Get Agent Secret:**
   - Click on the new node
   - Copy the **Secret** from the page

4. **Run the agent:**
   - Open **Jenkins Agent** from Applications folder
   - Or run: `~/jenkins-agent/run-agent.sh`

5. **Verify Connection:**
   - Check node status in Jenkins (should show "Connected")

### Phase 4: GitHub Webhook Configuration

**Option 1: Automated Setup (Recommended)**
```bash
chmod +x scripts/setup-webhook.sh
./scripts/setup-webhook.sh
```

**Option 2: Manual Setup**
1. Go to your GitHub repository → **Settings** → **Webhooks**
2. Click **Add webhook**
3. Payload URL: `http://your-jenkins-url:8080/github-webhook/`
4. Content type: `application/json`
5. Events: Select **Just the push event** and **Pull requests**
6. Click **Add webhook**

**Note:** For local development, use a tunneling service like [ngrok](https://ngrok.com/) to expose your Jenkins server:
```bash
ngrok http 8080
# Use the ngrok URL in webhook configuration
```

### Phase 5: Create Pipeline Job

1. **Create New Pipeline:**
   - Go to **New Item** → **Pipeline**
   - Name: `electron-build` (or your preference)
   - Click **OK**

2. **Configure Pipeline:**
   - **Pipeline Definition**: Pipeline script from SCM
   - **SCM**: Git
   - **Repository URL**: Your GitHub repository URL
   - **Credentials**: Add if repository is private
   - **Branches to build**: `*/main`, `*/qa`
   - **Script Path**: `Jenkinsfile`
   - **Save**

3. **Test the Pipeline:**
   - Click **Build Now**
   - Watch the build progress in **Blue Ocean** or **Console Output**

## 🔄 Migration Checklist

- [ ] Jenkins server running and accessible
- [ ] Windows agent connected and labeled `windows`
- [ ] macOS agent connected and labeled `macos`
- [ ] Node.js 20.x configured in Jenkins
- [ ] GitHub webhook configured
- [ ] Pipeline job created and tested
- [ ] Build artifacts archived correctly
- [ ] Team members have agent setup scripts
- [ ] Documentation shared with team
- [ ] Monitor builds for 1-2 weeks
- [ ] Disable GitHub Actions workflow (when ready)

## 🛠️ Troubleshooting

### Jenkins Won't Start

**Problem:** Docker container fails to start
```bash
# Check Docker is running
docker ps

# View Jenkins logs
docker-compose logs jenkins

# Check port conflicts
netstat -an | grep 8080  # Linux/macOS
netstat -an | findstr 8080  # Windows
```

**Solution:** Ensure ports 8080 and 50000 are not in use, or modify `docker-compose.yml` to use different ports.

### Agent Won't Connect

**Problem:** Agent shows "Disconnected" in Jenkins

**Solutions:**
1. Verify agent secret matches Jenkins configuration
2. Check Jenkins URL is correct and accessible
3. Ensure Java 11+ is installed on agent machine
4. Check firewall settings (port 50000)
5. View agent logs for error messages

### Build Fails with "Node.js not found"

**Problem:** Pipeline can't find Node.js

**Solutions:**
1. Verify NodeJS plugin is installed
2. Check Node.js tool configuration in Jenkins (Manage Jenkins → Global Tool Configuration)
3. Ensure tool name matches Jenkinsfile (`NodeJS-20`)
4. Verify Node.js version is set to `20.x`

### GitHub Webhook Not Triggering Builds

**Problem:** Pushes to GitHub don't trigger Jenkins builds

**Solutions:**
1. Verify webhook URL is correct
2. Check webhook delivery logs in GitHub (Settings → Webhooks → Recent Deliveries)
3. Ensure GitHub plugin is installed and configured
4. For local Jenkins, use ngrok or similar tunneling service
5. Check Jenkins logs: `docker-compose logs jenkins | grep webhook`

### Artifacts Not Archived

**Problem:** Build succeeds but no artifacts found

**Solutions:**
1. Verify `dist/` folder exists after build
2. Check artifact pattern in Jenkinsfile: `dist/**/*`
3. Ensure build actually creates files in `dist/`
4. Check workspace path in build logs

## 👥 Team Sharing Guide

### For Team Members

1. **Clone the repository:**
   ```bash
   git clone <repo-url>
   cd electron-jenkins-setup
   ```

2. **Set up an agent on your machine:**
   - Windows: Run `agents/windows-agent.ps1`
   - macOS: Run `agents/macos-agent.sh`

3. **Get connection details from team lead:**
   - Jenkins server URL
   - Agent name to use
   - Agent secret

4. **Start your agent:**
   - Use the desktop shortcut or run script
   - Keep it running while you're working

### For Team Leads

1. **Share Jenkins URL** with team
2. **Create agent nodes** in Jenkins for each team member
3. **Share agent secrets** securely (use password manager)
4. **Document any custom configurations**
5. **Set up monitoring** for build failures

## 🖥️ VM Deployment Notes

When ready to move to a VM:

1. **Choose VM Provider:**
   - AWS EC2 (t2.medium or larger)
   - Azure VM (Standard_B2s or larger)
   - DigitalOcean Droplet (4GB RAM minimum)
   - Google Cloud Compute Engine

2. **VM Requirements:**
   - 4GB RAM minimum (8GB recommended)
   - 2 CPU cores minimum
   - 50GB storage
   - Ubuntu 20.04+ or Windows Server

3. **Deployment Steps:**
   ```bash
   # On VM
   git clone <repo-url>
   cd electron-jenkins-setup
   
   # Install Docker
   curl -fsSL https://get.docker.com -o get-docker.sh
   sudo sh get-docker.sh
   
   # Start Jenkins
   ./scripts/run-jenkins.sh
   ```

4. **Security Considerations:**
   - Use firewall (UFW on Linux)
   - Set up SSL/TLS (Let's Encrypt)
   - Use strong passwords
   - Restrict agent connections to known IPs
   - Regular backups of `jenkins_home` volume

5. **Backup Strategy:**
   ```bash
   # Backup Jenkins data
   docker exec jenkins tar czf /tmp/jenkins-backup.tar.gz /var/jenkins_home
   docker cp jenkins:/tmp/jenkins-backup.tar.gz ./jenkins-backup-$(date +%Y%m%d).tar.gz
   ```

## 📚 Additional Resources

- [Jenkins Documentation](https://www.jenkins.io/doc/)
- [Pipeline Syntax](https://www.jenkins.io/doc/book/pipeline/syntax/)
- [GitHub Plugin](https://plugins.jenkins.io/github/)
- [NodeJS Plugin](https://plugins.jenkins.io/nodejs/)

## 🤝 Contributing

To improve this setup:
1. Fork the repository
2. Make your changes
3. Test thoroughly
4. Submit a pull request

## 📝 License

This setup is provided as-is for use with your Electron.js project.

## 🆘 Support

For issues or questions:
1. Check the Troubleshooting section
2. Review Jenkins logs: `docker-compose logs jenkins`
3. Check agent logs in agent working directory
4. Open an issue in the repository

---

**Happy Building! 🚀**

