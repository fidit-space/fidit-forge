# Zero to Hero: Building Your Own Enterprise Homelab

Welcome to the ultimate guide to setting up your own professional engineering lifestyle!

This wiki will take you from a blank computer to a fully containerized, beautifully documented enterprise homelab.

## Step 1: Install Docker (The Engine)
Docker is the engine that runs all our projects in isolated containers, meaning you'll never have to install PHP, Python, or Node.js on your computer directly.

*   **Mac/Windows:** Download [Docker Desktop](https://www.docker.com/products/docker-desktop).
*   **Linux:** Follow the official [Docker Engine instructions](https://docs.docker.com/engine/install/).
*   **Install DDEV:** We use DDEV to simplify Docker configuration. [Install DDEV here](https://ddev.com/get-started/).

## Step 2: Clone this Repository (The Blueprint)
This single command downloads our entire architectural blueprint.

```bash
git clone https://github.com/your-username/agy-monorepo.git
cd agy-monorepo
```

## Step 3: Run the Script (The Magic)
Whenever you start a new project, simply run our magic installer script. It will automatically branch off, copy the boilerplate, generate secure passwords, and boot the server.

```bash
./install.sh my-first-project
```

*Boom.* You now have a live site running at `https://my-first-project.ddev.site`.

## Step 4: Hook up your Second Brain (The Memory)
Open **Obsidian** and open the folder `agy-monorepo/Memory`. 

You can now start taking notes, planning architectures, and logging daily progress. Because the code is in the root and notes are in `Memory/`, your Obsidian stays incredibly fast!
