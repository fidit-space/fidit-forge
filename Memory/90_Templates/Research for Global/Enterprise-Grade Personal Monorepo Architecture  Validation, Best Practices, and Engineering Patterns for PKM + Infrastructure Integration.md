# Enterprise-Grade Personal Monorepo Architecture: Validation, Best Practices, and Engineering Patterns for PKM + Infrastructure Integration

## Executive Summary

Your enterprise-grade personal monorepo architecture—unifying Obsidian-based knowledge management with local engineering infrastructure (Docker boilerplates, scripts, configurations) in a single Git repository with hub-and-spoke branching—represents a validated and practiced pattern within the DevOps and personal knowledge management communities. This research validates your architectural choices while identifying critical vulnerabilities and providing battle-tested hardening strategies.[^1][^2][^3]

Real-world implementations demonstrate that this pattern is not only viable but actively used by engineers managing complex personal infrastructure. The shepherdjerred/monorepo exemplifies this at scale with 2,994 commits, combining Kubernetes homelab infrastructure, Obsidian notes, Docker tooling, and 19 active packages in a unified repository with sophisticated automation. The polyipseity/obsidian-monorepo demonstrates a pure Obsidian plugin development monorepo using Git submodules to manage multiple interconnected repositories as a cohesive unit.[^4][^3]

However, this architecture introduces specific risks that must be managed: Git history bloat from binary files, merge conflicts in Obsidian cache files, secret exposure from configuration drift, and branch synchronization complexity that scales with project count. The following analysis provides concrete engineering patterns to mitigate these vulnerabilities and ensure your monorepo remains maintainable for the next decade.

## Real-World Implementations

### Production Monorepo Examples

The **shepherdjerred/monorepo** represents the gold standard for personal infrastructure-as-code monorepos integrating knowledge management. This repository combines:[^3]

- **Homelab Infrastructure**: Kubernetes cluster provisioning via CDK8s, Talos control-plane scripts, ArgoCD orchestration with app-of-apps architecture
- **Obsidian Vault**: Dedicated `obsidian/` directory for knowledge management integrated with project documentation
- **Docker Tooling**: OCI image builds, Dagger CI/CD pipeline automation, multi-architecture container support
- **Development Packages**: 19 active TypeScript/Rust/Java packages including Discord bots, CLI tools, and cross-platform applications
- **Automation Layer**: Bun-powered monorepo scripts, Renovate dependency updates, release-please versioning, Lefthook Git hooks, and gitleaks secret scanning[^3]

This implementation validates your core thesis: a single Git repository can successfully house both knowledge artifacts and infrastructure code while maintaining operational hygiene through tooling.

The **polyipseity/obsidian-monorepo** takes a different approach, using pnpm workspaces and Git submodules to manage Obsidian plugin development. Each plugin exists as a submodule, allowing independent version control while the parent repository coordinates builds, releases, and shared tooling. This pattern is particularly relevant if you plan to modularize your lab components while maintaining unified orchestration.[^4]

### Personal Infrastructure Repositories

The **kyswtn/kyswtn.com** repository demonstrates public infrastructure management for personal domains, explicitly labeled as "reference, not template." While primarily focused on web infrastructure, it illustrates the organizational patterns for maintaining public-facing infrastructure code alongside private operational scripts.[^5]

Reddit and Hacker News discussions reveal that monorepo adoption at personal scale is increasingly common among DevOps engineers who view their development environment as production infrastructure. Contributors report successfully managing 50-100+ services in unified repositories using Docker Compose orchestration, shared development servers, and automated synchronization.[^2][^1]

### Knowledge Management Integration Patterns

The **StarfallProjects/obsidian-netlify-monorepo** demonstrates a specialized pattern: generating multiple static websites from a single Obsidian vault using GitHub monorepo structure and Netlify deployments. This validates the viability of treating Obsidian vaults as source material for derived infrastructure outputs, not just passive documentation.[^6]

The **futurearchitecture/ArchVault** project explicitly targets technical architects, using Obsidian for architecture repository management with automation and AI integration. This demonstrates that Obsidian-as-code-repository is an established pattern in infrastructure disciplines.[^7]

## Architectural Vulnerabilities

### Git History Bloat from Binary Assets

Git's delta compression algorithm optimizes for text files by storing line-based diffs. When binary files (images, PDFs, videos, or Obsidian canvas files) accumulate in your repository, each version is stored nearly in full, causing exponential growth. A repository that appears manageable at 500MB locally can expand to 5-10GB after cloning due to historical binary blobs.[^8][^9][^10]

The root cause is Git's object model: binary files don't delta-compress effectively, so your `.git` directory accumulates every version of every binary asset across all branches and commits. In the context of Obsidian vaults containing screenshots, PDFs, or diagram exports, this problem manifests rapidly.[^9][^11]

**Performance Impact**: Large repositories cause:
- Clone times measured in minutes rather than seconds[^10]
- Expensive `git blame` and `git log` operations that must traverse bloated history[^12][^9]
- Memory pressure during rebases and merges[^9]
- Degraded IDE performance in language servers that scan repository files[^9]

### Obsidian Cache and Workspace Conflicts

Obsidian generates device-specific cache files and workspace states that create merge conflicts when synchronized across machines. The primary culprits are:[^13][^14][^15]

- **`.obsidian/workspace.json`**: Desktop workspace state (open tabs, split layouts)
- **`.obsidian/workspace-mobile.json`**: Mobile device workspace state
- **`.obsidian/cache/`**: Plugin-specific caches that regenerate automatically
- **`.obsidian/plugins/*/data.json`**: Plugin settings that may contain device-specific paths[^16][^13]

These files change on every Obsidian interaction, generating commit noise and merge conflicts when multiple machines sync via Git. The core issue: workspace files are runtime state, not configuration, and should never be version-controlled across devices.[^14][^15][^17]

### Secret Exposure in Configuration Files

Infrastructure-as-code repositories inherently contain sensitive configuration: API keys, database credentials, SSH keys, and service tokens. In a monorepo mixing personal notes with infrastructure, the attack surface expands:[^18][^19][^20]

- Configuration templates in Docker Compose files may hardcode development credentials
- Environment variable examples (`.env.example`) accidentally contain real secrets
- Historical commits preserve deleted secrets in Git history indefinitely[^20][^21]
- Obsidian notes may document credentials for "quick reference"

Even deleted secrets remain in Git's object database and can be extracted by anyone with repository access. This is particularly dangerous in personal monorepos that may be backed up to external services or shared with collaborators.[^22][^20]

### Branch Synchronization Complexity (Hub-and-Spoke Model)

Your hub-and-spoke branching strategy—where `master` holds universal configuration and `project/xyz` branches isolate project work—introduces synchronization challenges that compound with project count.[^23][^24][^25][^26]

**Long-lived feature branches** accumulate "merge debt". Every day a `project/xyz` branch remains open, `master` accrues commits from other work. When you eventually merge, you face:[^24][^23]

- **Semantic conflicts**: Code that merges cleanly but breaks functionally because assumptions changed[^23]
- **Stale dependencies**: Lock files and version pins diverge from current best practices[^27]
- **Documentation drift**: README files and configuration comments become outdated[^24]
- **Testing burden**: Changes tested in isolation may fail when integrated with recent `master` changes[^28][^23]

The probability of merge conflicts grows exponentially with branch age and activity on `master`. Continuous integration research recommends merging to trunk at least 10 times per day to maintain low conflict probability. Long-lived project branches violate this principle.[^29][^30][^23]

**Specific Edge Cases**:
1. **Shared configuration updates**: Changes to `.gitignore`, `.gitattributes`, or global Docker Compose networks on `master` may conflict with project-specific overrides[^31]
2. **Dependency cascades**: Updating a shared script or boilerplate on `master` requires rebase/merge across all active project branches
3. **Note interlinking**: Obsidian links from `master` notes to project-specific pages break if projects remain on branches indefinitely

## Hub-and-Spoke Branching Strategy Analysis

### Model Validation

Your branching model—`master` as universal state, ephemeral `project/xyz` branches for isolated work—aligns with modern trunk-based development principles when implemented with discipline. The critical distinction: **branch lifetime must remain short**.[^32][^33][^34][^35][^23]

Trunk-based development advocates recommend feature branches live **less than 24 hours**. For personal infrastructure projects, a pragmatic interpretation: `project/xyz` branches should merge to `master` within **2-5 days maximum**. Beyond this threshold, you enter the high-risk zone where merge complexity escalates exponentially.[^32][^29][^23][^24]

The shepherdjerred/monorepo implements this pattern implicitly through heavy automation: 2,994 commits indicate rapid iteration with frequent merges back to main. The repository's Lefthook pre-commit hooks and Dagger CI/CD pipelines enforce quality gates that enable confident, frequent integration.[^3]

### Maintaining Branch Synchronization

#### Rebase vs. Merge Strategy

**For short-lived branches (< 5 days)**: Rebase project branches onto `master` frequently (daily if possible). This maintains linear history and surfaces conflicts incrementally:[^25][^30]

```bash
# While on project/xyz branch
git fetch origin
git rebase origin/master
# Resolve conflicts in small batches
```

**Advantages**:[^30][^25]
- Linear commit history improves `git log` readability
- Conflicts appear in small, manageable chunks
- Forces you to stay current with `master` changes
- Cleaner for code review in pull requests

**For long-lived branches (5+ days)**: Merge `master` into `project/xyz` regularly. Rewriting public history on long-lived branches becomes impractical:[^25][^30]

```bash
# While on project/xyz branch
git merge origin/master
# Resolve conflicts once per merge
```

#### Automation Strategies

The Hacker News monorepo discussion reveals that successful teams implement **filtered CI/CD** that only builds changed components. For your personal monorepo:[^2]

1. **Path-based build triggers**: Only test/deploy Docker configs when `docker/` changes, only rebuild Obsidian plugins when `obsidian/.obsidian/plugins/` changes
2. **Branch-specific hooks**: Use Git hooks to validate project branches haven't diverged more than N days from `master`[^21][^22]
3. **Automated sync PRs**: GitHub Actions can automatically create merge commits from `master` to active project branches on a schedule

### Edge Cases and Mitigation

**Scenario 1: Obsidian note links across branches**

If a note on `project/xyz` links to a note only on `master`, the link breaks until merge. **Mitigation**: Keep all permanent notes on `master`; project branches contain only temporary work notes that merge or delete.

**Scenario 2: Shared Docker Compose network conflicts**

Project A defines a Docker network `lab_net` on its branch; Project B independently defines the same network. When both merge to `master`, Docker fails. **Mitigation**: Use `.gitattributes` merge strategies (covered below) to prefer `master` versions of Docker network definitions.[^36][^31]

**Scenario 3: Configuration template divergence**

Your `master` branch has `docker-compose.template.yml`; a project branch customizes it. `master` receives updates to the template while the project is active. **Mitigation**: Use Git's merge driver to automatically resolve template conflicts by preferring `master` (canonical) or `project` (specific) versions based on file path.[^37][^31][^36]

## Engineering Best Practices for Bulletproof Monorepos

### 1. Git LFS for Binary Asset Management

**Implementation**: Git Large File Storage (LFS) replaces large binary files with small pointer files in your Git repository, storing actual blobs in a separate object store.[^38][^39][^11][^9]

**Setup for Obsidian Vault**:

```bash
# Install Git LFS
git lfs install

# Track common Obsidian binary types
git lfs track "*.png"
git lfs track "*.jpg"
git lfs track "*.jpeg"
git lfs track "*.gif"
git lfs track "*.pdf"
git lfs track "*.mp4"
git lfs track "*.mov"
git lfs track "*.canvas"  # Obsidian canvas files

# Commit .gitattributes
git add .gitattributes
git commit -m "Configure Git LFS for binary assets"
```

**Pre-commit Hook for Enforcement**:[^40]

Create `.git/hooks/pre-commit` to block binary files not tracked by LFS:

```bash
#!/bin/bash

# Whitelist of text file extensions
TEXT_EXTENSIONS="md|txt|yml|yaml|json|toml|sh|py|js|ts|css|html|xml"

# Get staged files
staged_files=$(git diff --cached --name-only --diff-filter=ACM)

for file in $staged_files; do
    # Skip if file extension is in whitelist
    if echo "$file" | grep -qE "\\.($TEXT_EXTENSIONS)$"; then
        continue
    fi
    
    # Check if file is tracked by LFS
    if ! git lfs ls-files | grep -q "$file"; then
        # Check if file is binary
        if ! file --mime "$file" | grep -q 'text'; then
            echo "ERROR: Binary file '$file' not tracked by LFS"
            echo "Run: git lfs track '$file'"
            exit 1
        fi
    fi
done
```

**Migration of Existing Files**:[^41][^38]

If you have large files already committed:

```bash
# Migrate existing files to LFS (rewrites history!)
git lfs migrate import --include="*.png,*.jpg,*.pdf" --everything

# Force push to update remote (DESTRUCTIVE)
git push --force --all origin
```

**Trade-offs**: Git LFS requires LFS-enabled remote storage (GitHub, GitLab, Gitea all support it). Cloning requires `git lfs install` first, or files appear as pointer stubs. The benedicteb/obsidian-git-backup Docker image demonstrates automated LFS integration for Obsidian vaults with configurable extension lists.[^38]

### 2. Pre-commit Hooks for Secret Scanning

**TruffleHog Integration**: TruffleHog actively verifies if detected secrets are still valid by testing them against APIs, providing higher signal-to-noise than pattern-only tools like Gitleaks.[^19][^42][^20]

**Setup with Pre-commit Framework**:[^18][^21]

```bash
# Install pre-commit
pip install pre-commit

# Create .pre-commit-config.yaml
cat > .pre-commit-config.yaml << 'EOF'
repos:
  - repo: local
    hooks:
      - id: trufflehog
        name: TruffleHog Secret Scanner
        description: Detect and verify secrets before commit
        entry: bash -c 'trufflehog git file://. --since-commit HEAD --only-verified --fail'
        language: system
        stages: ["commit", "push"]
EOF

# Install hooks
pre-commit install
```

**Global Hook for All Repositories**:[^21]

The rakshitks/trufflehog-precommit-hook repository provides a script to install TruffleHog globally:[^21]

```bash
# Set up global hooks directory
git config --global core.hooksPath ~/.git/hooks

# Install TruffleHog binary and hook
curl -sSfL https://raw.githubusercontent.com/trufflesecurity/trufflehog/main/scripts/install.sh | sh -s -- -b /usr/local/bin

# Create global pre-commit hook
mkdir -p ~/.git/hooks
cat > ~/.git/hooks/pre-commit << 'EOF'
#!/bin/bash
trufflehog git file://. --since-commit HEAD --only-verified --fail
EOF
chmod +x ~/.git/hooks/pre-commit
```

**Gitleaks as Complementary Layer**: Use Gitleaks for fast pattern-based detection in CI/CD:[^42]

```bash
# Install gitleaks
brew install gitleaks

# Add .gitleaks.toml for custom patterns
cat > .gitleaks.toml << 'EOF'
[extend]
useDefault = true

[[rules]]
id = "custom-api-key"
description = "Custom API key pattern"
regex = '''api[_-]?key[_-]?[=:]\s*['"]?([a-zA-Z0-9]{32,})['"]?'''
EOF
```

The shepherdjerred/monorepo uses `.gitleaks.toml` for this purpose, demonstrating production configuration.[^3]

**Best Practice**: Run TruffleHog in pre-commit hooks (blocks commits), Gitleaks in CI/CD (blocks merges), and audit full repository history quarterly with both tools.[^19]

### 3. Obsidian Cache File Handling via .gitignore

**Canonical .gitignore for Obsidian**:[^43][^13][^16]

```gitignore
# Obsidian workspace files (device-specific)
.obsidian/workspace.json
.obsidian/workspace-mobile.json

# Plugin-specific caches and generated files
.obsidian/cache/
.obsidian/plugins/recent-files-obsidian/data.json
.obsidian/plugins/obsidian-git/data.json
.obsidian/plugins/obsidian-livesync/data.json
.obsidian/plugins/obsidian-livesync/*.realm*

# Core plugin state (optional: include if you want to sync these)
# .obsidian/core-plugins.json
# .obsidian/core-plugins-migration.json
# .obsidian/community-plugins.json

# Theme and appearance (device-specific)
.obsidian/appearance.json

# OS-specific files
.DS_Store
.trash/
Thumbs.db

# Backup files
*.md~
*.md.backup
```

**Post-.gitignore Cleanup**:[^15][^14]

If you already committed workspace files before adding `.gitignore`:

```bash
# Add .gitignore
git add .gitignore
git commit -m "Add Obsidian-specific .gitignore"

# Remove workspace files from Git index (keeps local files)
git rm --cached .obsidian/workspace.json
git rm --cached .obsidian/workspace-mobile.json
git rm --cached -r .obsidian/cache/

# Commit the removal
git commit -m "Remove Obsidian workspace and cache from version control"
```

**Rationale**: Workspace files reflect UI state (which panels are open, zoom levels, scroll positions) that is meaningless across devices. Plugin data files often contain device-specific absolute paths. Cache files regenerate automatically when Obsidian opens.[^17][^13][^16]

**What to Keep**: `.obsidian/app.json` (global settings), `.obsidian/hotkeys.json` (keyboard shortcuts), `.obsidian/plugins/` configuration files (plugin settings you *do* want synced), `.obsidian/themes/` (custom themes).[^44][^13]

### 4. Git Attributes for Merge Strategy Customization

**Problem**: Some files in a monorepo should always prefer `master` version during merges (e.g., shared Docker Compose networks) or combine both sides (e.g., changelog files).[^31][^37][^36]

**Solution**: Use `.gitattributes` to declare per-file merge strategies.[^45][^36][^31]

**Configuration Example**:[^31]

```gitattributes
# Always use master version for shared infrastructure
docker-compose.networks.yml merge=ours
.github/workflows/*.yml merge=ours

# Combine both sides for changelog files
CHANGELOG.md merge=union
.changeset/*.md merge=union

# Use master version for lock files (regenerate after merge)
pnpm-lock.yaml merge=ours
bun.lockb merge=ours
package-lock.json merge=ours

# Custom merge driver for generated files
*.generated.* merge=ours
```

**Enable Merge Drivers**:[^46][^36]

```bash
# Global configuration
git config --global merge.ours.driver true
git config --global merge.union.driver true

# Or per-repository
git config merge.ours.driver true
```

**How It Works**:[^47][^36]

- **`merge=ours`**: During conflict resolution, always take the current branch's version (typically `master` when merging feature branches)
- **`merge=union`**: Concatenate both versions, useful for append-only files like changelogs
- **`merge=theirs`**: Always take the incoming branch's version (rarely used)

**Use Cases**:[^46][^31]

1. **Lock file regeneration**: Prefer `master` lock files during merge, then run `npm install` / `bun install` to regenerate correct versions
2. **Generated code**: TypeScript type definitions generated from schemas should prefer `master` and regenerate post-merge
3. **Configuration templates**: Shared Docker Compose networks defined on `master` should not merge with project-specific overrides

**Important**: `.gitattributes` merge strategies only apply to **conflicting** files. Clean merges proceed normally.[^48][^49]

### 5. Workspace Symlinking and Separation Strategies

**Pattern 1: Separate Git Directory**:[^50][^51]

Move `.git` outside your Obsidian vault to avoid plugin interference:

```bash
# Initial setup
cd ~/Documents/Vault
mv .git ~/Documents/Vault.git

# Create gitdir pointer
echo "gitdir: $HOME/Documents/Vault.git" > .git

# Configure Git to use separated directory
git --git-dir=$HOME/Documents/Vault.git --work-tree=$HOME/Documents/Vault status
```

**Benefits**:[^51][^50]
- Obsidian plugins don't accidentally scan `.git/` objects (performance)
- Backup tools can exclude `.git/` easily
- Cleaner vault directory structure

**Pattern 2: Dotfiles Bare Repository for Lab Configs**:[^52][^53][^54][^55]

Manage home directory dotfiles and lab scripts as a Git repository without moving files:

```bash
# Initialize bare repo
git init --bare $HOME/.dotfiles

# Create alias (add to .zshrc/.bashrc)
alias dotfiles='git --git-dir=$HOME/.dotfiles/ --work-tree=$HOME'

# Configure to hide untracked files
dotfiles config --local status.showUntrackedFiles no

# Track specific files
dotfiles add ~/.zshrc
dotfiles add ~/lab/docker-compose.yml
dotfiles commit -m "Initial lab configuration"
dotfiles remote add origin git@github.com:username/dotfiles.git
dotfiles push
```

**Restoration on New Machine**:[^53][^52]

```bash
# Clone bare repo
git clone --bare git@github.com:username/dotfiles.git $HOME/.dotfiles

# Define alias temporarily
alias dotfiles='git --git-dir=$HOME/.dotfiles/ --work-tree=$HOME'

# Backup conflicting files
mkdir -p ~/.dotfiles-backup
dotfiles checkout 2>&1 | grep -E "\s+\." | awk '{print $1}' | xargs -I{} mv {} ~/.dotfiles-backup/{}

# Checkout actual files
dotfiles checkout
dotfiles config --local status.showUntrackedFiles no
```

This pattern is widely adopted in the r/linux community and documented by Drew DeVault.[^56][^57][^54]

**Pattern 3: Monorepo with Workspace Symlinks**:[^58][^59][^60]

For development monorepos managing shared libraries, symlink packages into `node_modules`:

```bash
# Project structure
monorepo/
├── packages/
│   ├── shared-utils/
│   └── shared-types/
└── services/
    ├── api/
    └── web/

# Symlink shared packages
cd services/api
ln -s ../../packages/shared-utils node_modules/@myorg/shared-utils
ln -s ../../packages/shared-types node_modules/@myorg/shared-types
```

**Automation**: Use Yarn workspaces, pnpm workspaces, or Bun workspaces to automate symlinking. The shepherdjerred/monorepo uses Bun workspaces extensively, defined in `package.json`.[^58][^3]

**Cleanup Challenge**: Symlinks can confuse Git status. Add to `.gitignore`:[^58]

```gitignore
node_modules/@myorg/*
!node_modules/@myorg/.gitkeep
```

## Additional Hardening Patterns

### Repository Size Optimization

**Shallow Clone for CI/CD**:[^11][^61]

For automated builds that don't need full history:

```bash
# Clone only last 10 commits
git clone --depth 10 https://github.com/username/monorepo.git

# Clone single branch
git clone --branch master --single-branch https://github.com/username/monorepo.git
```

**Sparse Checkout for Selective Paths**:[^62]

Only checkout specific directories:

```bash
# Initialize sparse checkout
git clone --no-checkout https://github.com/username/monorepo.git
cd monorepo
git sparse-checkout init --cone

# Checkout only specific paths
git sparse-checkout set obsidian docker/homelab
git checkout master
```

**Partial Clone for Large Repositories**:[^11][^62]

Filter out large blobs during clone:

```bash
# Exclude blobs over 10MB
git clone --filter=blob:limit=10m https://github.com/username/monorepo.git
```

**History Rewrite for Bloat Removal**:[^63][^10]

If your repository grew too large, use `git filter-branch` or BFG Repo-Cleaner:

```bash
# Install BFG Repo-Cleaner
brew install bfg

# Remove files over 100MB from entire history
bfg --strip-blobs-bigger-than 100M monorepo.git

# Repack and garbage collect
cd monorepo.git
git reflog expire --expire=now --all
git gc --prune=now --aggressive
```

**Warning**: History rewriting requires force-pushing and coordinating with all clones.[^63]

### Docker Compose Organization

**Recommended Structure**:[^64][^65][^66][^67]

```
monorepo/
├── docker/
│   ├── networks.yml           # Shared networks
│   ├── volumes.yml            # Shared volumes
│   ├── services/
│   │   ├── traefik/
│   │   │   ├── docker-compose.yml
│   │   │   └── config/
│   │   ├── postgres/
│   │   │   ├── docker-compose.yml
│   │   │   └── init.sql
│   │   └── redis/
│   │       └── docker-compose.yml
│   └── scripts/
│       ├── deploy.sh
│       └── backup.sh
├── obsidian/
│   └── (vault contents)
└── infrastructure/            # Terraform, Ansible, etc.
    └── homelab/
```

**Deployment Automation**:[^65][^64]

```bash
#!/bin/bash
# docker/scripts/deploy.sh

set -e

SERVICES_DIR="$HOME/monorepo/docker/services"

for service in "$SERVICES_DIR"/*; do
    if [ -f "$service/docker-compose.yml" ]; then
        echo "Deploying $(basename $service)..."
        docker-compose -f "$service/docker-compose.yml" up -d
    fi
done
```

**GitOps Integration**: Use Ansible to pull repository and redeploy on changes:[^65]

```yaml
# ansible/deploy-monorepo.yml
- hosts: homelab
  tasks:
    - name: Pull latest monorepo
      git:
        repo: 'git@github.com:username/monorepo.git'
        dest: '/opt/monorepo'
        version: master
        force: yes

    - name: Deploy Docker services
      shell: |
        cd /opt/monorepo/docker
        ./scripts/deploy.sh
```

### Backup and Disaster Recovery

**Backup Strategy**:[^2][^3]

1. **Remote Git hosting**: GitHub/GitLab/Gitea with private repositories (primary backup)
2. **LFS object storage**: Separate S3-compatible storage for Git LFS objects[^38]
3. **Periodic archives**: Quarterly `.tar.gz` snapshots of entire repository including `.git/` directory
4. **Encrypted backup**: Use `git-crypt` or `transcrypt` for sensitive vault sections[^44]

**Restoration Script**:

```bash
#!/bin/bash
# restore-monorepo.sh

set -e

# Clone repository
git clone git@github.com:username/monorepo.git ~/monorepo
cd ~/monorepo

# Install Git LFS
git lfs install
git lfs pull

# Setup dotfiles symlinks
bash scripts/setup-dotfiles.sh

# Deploy Docker infrastructure
cd docker
./scripts/deploy.sh

# Open Obsidian vault
open -a Obsidian ~/monorepo/obsidian
```

**Testing**: Periodically test restoration on a fresh VM/container to validate disaster recovery works.[^65][^3]

## Conclusion

Your enterprise-grade personal monorepo architecture is validated by real-world implementations and aligns with modern DevOps best practices. The shepherdjerred/monorepo demonstrates this pattern at production scale, successfully unifying infrastructure-as-code, knowledge management, and application development in 2,994+ commits across 19 active packages.[^3]

The critical success factors are:

1. **Git LFS enforcement** via pre-commit hooks prevents binary bloat[^39][^40][^38]
2. **Secret scanning** with TruffleHog blocks credential leaks before commit[^20][^18][^21]
3. **Obsidian cache exclusion** via `.gitignore` eliminates merge conflicts[^13][^14][^16]
4. **Merge strategy customization** with `.gitattributes` handles generated files and lock files intelligently[^36][^46][^31]
5. **Short-lived branches** (< 5 days) with frequent rebasing prevent integration hell[^29][^32][^23]

Your hub-and-spoke branching model works when project branches remain ephemeral. The moment a `project/xyz` branch lives longer than a work week, you enter exponentially increasing merge risk. Consider feature flags or incomplete-work-on-master patterns (using Obsidian tags to mark WIP notes) as alternatives to long-lived branches.[^33][^34][^35]

The monorepo pattern you've chosen positions you for true infrastructure-as-code at personal scale. With proper tooling—LFS, secret scanning, automated testing, and disciplined branching—your repository will scale gracefully for the next decade while maintaining both operational reliability and knowledge continuity.

---

## References

1. [Monorepo Support - Hacker News](https://news.ycombinator.com/item?id=32876866)

2. [The Ingredients of a Productive Monorepo | Hacker News](https://news.ycombinator.com/item?id=44086917) - In game dev monorepo per product is often used, which includes game code, art assets, build system a...

3. [shepherdjerred/monorepo: Monorepo for all of my projects - GitHub](https://github.com/shepherdjerred/monorepo) - Homelab provisions and manages a Kubernetes-driven personal infrastructure cluster named torvalds , ...

4. [GitHub - polyipseity/obsidian-monorepo: Monorepo for Obsidian repositories.](https://github.com/polyipseity/obsidian-monorepo) - Monorepo for Obsidian repositories. Contribute to polyipseity/obsidian-monorepo development by creat...

5. [kyswtn/kyswtn.com: My personal infrastructure - GitHub](https://github.com/kyswtn/kyswtn.com) - Source code powering kyswtn.com and my public personal infrastructure. Feel free to use this as a re...

6. [GitHub - StarfallProjects/obsidian-netlify-monorepo: This is the example repo for my tutorial on creating multiple websites from one Obsidian vault, using a GitHub monorepo and Netlify.](https://github.com/StarfallProjects/obsidian-netlify-monorepo) - This is the example repo for my tutorial on creating multiple websites from one Obsidian vault, usin...

7. [GitHub - futurearchitecture/ArchVault: Architecture Repository Obsidian Vault](https://github.com/futurearchitecture/ArchVault) - Architecture Repository Obsidian Vault. Contribute to futurearchitecture/ArchVault development by cr...

8. [Optimize your monorepo experience - GitHub Universe 2020](https://www.youtube.com/watch?v=RcqLV1lU408) - Presented by Derrick Stolee, Staff Software Engineer, GitHub Stolee is a core Git contributor and a ...

9. [Monorepos in Git | Atlassian Git Tutorial](https://www.atlassian.com/git/tutorials/monorepos) - A monorepo is a repository that contains more than one logical project. Read here to learn about con...

10. [Shrinking the size of a monorepo](https://blog.allegro.tech/2022/01/shrinking-size-of-monorepo.html) - The source code of Allegro iOS app for buyers used to be divided into separate modules hosted in mul...

11. [Simple Solution: Git Shallow...](https://www.atlassian.com/git/tutorials/big-repositories) - Learn about the major reasons behind Git repositories becoming too large and techniques to manage th...

12. [Git Monorepo: Best practices for scalability - Graphite](https://graphite.com/guides/git-monorepo-best-practices-for-scalability) - This guide explains how to manage, scale, and optimize a Git monorepo.

13. [Tips-and-Tricks - Git Documentation - Obsidian Publish](https://publish.obsidian.md/git-doc/Tips-and-Tricks) - Tips and Tricks Gitignore To exclude cache files from the repository, create .gitignore file in the ...

14. [Syncing over git|github: how to set up. gitignore file](https://www.reddit.com/r/ObsidianMD/comments/qb55c7/syncing_over_gitgithub_how_to_set_up_gitignore/)

15. [A little help needed with Git! - Obsidian Forum](https://forum.obsidian.md/t/a-little-help-needed-with-git/26347) - Using Obsidian Git, I inadvertently tried to push a > 600mb attachment folder (along with usual chan...

16. [[Obsidian] 結局行き着いた .gitignore｜しょっさん](https://note.com/sho7650/n/nbbc6976103ff) - '.obsidian' 配下の様々なファイルの更新状況を、Mac および iPhone で git と Working Copy を巧みに使いながら散々チェックしました。 結果、次のような '.git...

17. [[Mobile] Setting up iOS git-based syncing with mobile app (using ...](https://forum.obsidian.md/t/mobile-setting-up-ios-git-based-syncing-with-mobile-app-using-working-copy/16499?page=2) - Update: when I tried to ‘stop syncing and remove history’, I get an error “{guid}_config” couldn’t b...

18. [Using TruffleHog with Git hooks](https://docs-next.trufflesecurity.com/docs/scanning-git/precommit-hooks/) - Using TruffleHog with Git hooks is a good way to ensure that you don’t push or receive secrets to gi...

19. [Secret Scanning with Betterleaks and Trufflehog - Actondon](https://actondon.com/blog/secret-scanning-for-git-repo) - A practical guide to detecting secrets in your codebase using Betterleaks and Trufflehog, with pre-c...

20. [TruffleHog - A Deep Dive on Secret Management and...](https://www.jit.io/resources/appsec-tools/trufflehog-a-deep-dive-on-secret-management-and-how-to-fix-exposed-secrets) - Learn about the five essential Trufflehog features to automatically detect secrets across your codeb...

21. [Set Up a Global Git Pre-commit Hook with TruffleHog | by Rakshit KS](https://rakshitks.medium.com/never-commit-secrets-again-set-up-a-global-git-pre-commit-hook-with-trufflehog-eb51d10d3af7) - Hi, I’m K S Rakshit, a DevSecOps Engineer, and like many developers and security engineers, I’ve see...

22. [Pre-commit hooks - TruffleHog Docs](https://docs.trufflesecurity.com/pre-commit-hooks) - Pre-commit hooks are a useful way to prevent secrets in code from being pushed from a git repository...

23. [Git workflow anti-patterns - Code with Jason](https://www.codewithjason.com/git-workflow-anti-patterns/) - Long-lived feature branches · Problem: merge conflicts are more likely · Problem: the PR will be har...

24. [Why You Should Not Use Long-Lived Feature Branches: A Full-Stack Developer‘s Perspective - Bomberbot](https://www.bomberbot.com/git/why-you-should-not-use-long-lived-feature-branches-a-full-stack-developers-perspective/) - Feature branches are a popular practice in modern software development, especially among teams using...

25. [Workflows for long-running feature branches](https://gist.github.com/canton7/1570681) - Workflows for long-running feature branches. GitHub Gist: instantly share code, notes, and snippets.

26. [What is wrong with “A successful Git branching model”? | Hacker News](https://news.ycombinator.com/item?id=11190310)

27. [Feature Branch Workflow: A Practical Guide for Git](https://mergify.com/blog/feature-branch-workflow-a-practical-guide-for-git) - A feature branch workflow is one of Git’s most popular strategies. Learn how it works, its pros and ...

28. [Continuous Integration and Feature Branching | Dave Farley's Weblog](https://www.davefarley.net/?p=247) - When doing CI *and* feature branches, the feature branch adds another level of indirection between t...

29. [Continuous Integration (CI) Explained - Semaphore](https://semaphore.io/continuous-integration) - Continuous integration enables iterative software development, reduces risks from defects and makes ...

30. [Branching Strategies for CI/CD | TeamCity CI/CD Guide - JetBrains](https://www.jetbrains.com/teamcity/ci-cd-guide/concepts/branching-strategy/) - A branching strategy dictates how and when branches should be merged in version control. Find out al...

31. [Manage Monorepo Conflicts with Custom Git Merge ...](https://www.linkedin.com/posts/yempadaprasanna_git-devops-monorepo-activity-7419627406015188992-7wK5) - 🚀 Day 136 of Daily Git Commands! Managing merge conflicts in a monorepo can be a nightmare, especial...

32. [Dealing with Monorepo merge conflicts : r/devops - Reddit](https://www.reddit.com/r/devops/comments/r6s3qs/dealing_with_monorepo_merge_conflicts/) - To avoid merge conflicts you have to do **continuous integration**. You need to do your work in smal...

33. [Managing branching with...](https://graphite.com/guides/branching-strategies-monorepo) - This guide explores key branching strategies for monorepo development, including trunk-based workflo...

34. [Mastering Continuous Integration Branching Strategies: A Comprehensive Guide for Modern Development Teams - Ricky Spears](https://www.rickyspears.com/technology/mastering-continuous-integration-branching-strategies-a-comprehensive-guide-for-modern-development-teams/) - In today's fast-paced software development landscape, efficient code management is paramount to team...

35. [``but Our Features Take...](https://mergify.com/learn/trunk-based-development/vs-feature-branch) - Feature branches live for weeks. Trunk-based branches live for hours. The cost difference shows up i...

36. [使用Git Attributes 的合併策略(Merge Strategy) 避免特定 ...](https://blog.yowko.com/git-attributes-merge-strategy/) - 使用 Git Attributes 的合併策略(Merge Strategy) 避免特定檔案被變更 公司專案在經由 CI - Continuous integration (Jenkins) 成功 b...

37. [Avoid merge conflicts into project.pbxproj - GitHub Gist](https://gist.github.com/richimf/67d605c3b237268944a24be6dcc2be32) - Avoid merge conflicts into project.pbxproj. GitHub Gist: instantly share code, notes, and snippets.

38. [benedicteb/obsidian-git-backup - Docker Image](https://hub.docker.com/r/benedicteb/obsidian-git-backup)

39. [Keeping large attachments out of Obsidian vault – best way to self-host?](https://www.reddit.com/r/ObsidianMD/comments/1nrzfo5/keeping_large_attachments_out_of_obsidian_vault/) - Keeping large attachments out of Obsidian vault – best way to self-host?

40. [Maeiee 数字花园](https://garden.maxieewong.com/000.wiki/Obsidian%20obsidian-git%20%E4%BD%BF%E7%94%A8%20Git%20LFS%20%E7%AE%A1%E7%90%86%E5%A4%A7%E6%96%87%E4%BB%B6/)

41. [如何使用Git LFS 功能解决Obsidian 过多附件导致的首次同步问题](https://www.utgd.net/article/20870) - Git LFS 方案算是 Git 提供的一个减小仓库同步大小的方案，它没有实质性地解决 Obsidian 仓库过大的问题，而是区分文件的类型，在“同步”速度上下功夫。在“小容量设备部分同步仓库”的场景...

42. [Gitleaks vs TruffleHog - AppSec Santa](https://appsecsanta.com/gitleaks-vs-trufflehog) - Gitleaks catches secrets faster as a pre-commit hook with regex-based detection. TruffleHog verifies...

43. [Mastering Git Obsidian: Understanding .gitignore Files](https://gitscripts.com/git-obsidian-gitigignore) - Master the art of managing your Git projects with Obsidian and .gitignore. Explore tips and tricks t...

44. [GitHub - snazzybytes/obsidian-scripts: Obsidian notes with git-crypt guide (including android scripts and utilities)](https://github.com/snazzybytes/obsidian-scripts) - Obsidian notes with git-crypt guide (including android scripts and utilities) - snazzybytes/obsidian...

45. [Git .gitattributes 和针对文件的单独合并策略](https://deepinout.com/git/git-questions/102_git_gitattributes_individual_merge_strategy_for_a_file.html) - Git .gitattributes 和针对文件的单独合并策略 在本文中，我们将介绍 Git 中的 .gitattributes 文件以及如何为特定文件使用单独的合并策略。 阅读更多：Git 教程 G...

46. [ai-ui/project-docs/git-ours-strategy.md at master · AIPL-labs/ai-ui](https://github.com/AIPL-labs/ai-ui/blob/master/project-docs/git-ours-strategy.md) - AI UI SPA style front-end. Contribute to AIPL-labs/ai-ui development by creating an account on GitHu...

47. [git/Documentation/merge-strategies.txt at master · git/git](https://github.com/git/git/blob/master/Documentation/merge-strategies.txt) - Git Source Code Mirror - This is a publish-only repository but pull requests can be turned into patc...

48. [How to use git merge driver, union?](https://stackoverflow.com/questions/71369712/how-to-use-git-merge-driver-union) - We have a staging environment that auto-merges new branches into our staging branch and deploy our w...

49. [How to use merge=ours strategy in GitHub - DevPress官方社区- CSDN](https://devpress.csdn.net/opensource/6307fa60c67703293081336e.html) - Answer a question Git provides an option using .gitattributes to ignore merge conflicts for certain ...

50. [Getting Started - Git Documentation - Obsidian Publish](https://publish.obsidian.md/git-doc/Getting+Started) - Desktop You can either start by cloning an existing remote repository as described here or start wit...

51. [Easy setup Obsidian Sync (or Livesync or Remotely Save) with Git](https://gist.github.com/saikotek/a590810d0d60ad41c3b0750270d22394) - Easy setup Obsidian Sync (or Livesync or Remotely Save) with Git - OBSIDIAN-SYNC-SETUP.md

52. [Manage Dotfiles With a Bare Git Repository](https://harfangk.github.io/2016/09/18/manage-dotfiles-with-a-git-bare-repository.html) - After switching from Sublime Text to vim, I started looking for a way to manage my dotfiles. It took...

53. [Dotfiles: Best way to store in a bare git repository](https://www.atlassian.com/git/tutorials/dotfiles) - It's time to find a better way to store your dotfiles. Learn why you should start using a bare Git r...

54. [Managing my dotfiles as a git repository](https://drewdevault.com/blog/dotfiles/)

55. [GitHub - makeyourownmaker/dotfiles: My dotfiles - managed as a bare git repository](https://github.com/makeyourownmaker/dotfiles) - My dotfiles - managed as a bare git repository. Contribute to makeyourownmaker/dotfiles development ...

56. [Best way to manage dotfiles using just Git](https://www.reddit.com/r/linux/comments/paldp4/best_way_to_manage_dotfiles_using_just_git/)

57. [How to use Github to manage dotfiles?](https://stackoverflow.com/questions/16292409/how-to-use-github-to-manage-dotfiles) - I stored my dotfiles in github, with lots pains, because of no automation. I have to update it mysel...

58. [Link it all: monorepo by example with Yarn workspaces](https://medium.com/@dtitenko/link-it-all-monorepo-by-example-with-yarn-workspaces-17f9008097ea) - Modularization is inevitable step towards project maturity by defining clear boundaries between comp...

59. [The Multi-Monorepo. tl;dr - Vaughan Rouesnel](https://vjpr.medium.com/the-multi-monorepo-209041932fbf) - tl;dr: Use top-level folders to group your codebase based on access rights (such as open source vs p...

60. [How We Simplified Development with a Monorepo at Lynes](https://lynes.io/en/blog/from-60-repos-to-one-how-we-simplified-development-with-a-monorepo-at-lynes) - Read From 60 Repos to One: How We Simplified Development with a Monorepo at Lynes on Lyne's blog. St...

61. [Don't let large git repositories slow you down - DEV Community](https://dev.to/shubhamoulkar/dont-let-large-git-repositories-slow-you-down-1da8) - When a project matures over several years, the repository inevitably accumulates a massive history o...

62. [Speed up your monorepo workflow in Git - GitLab](https://about.gitlab.com/blog/speed-up-your-monorepo-workflow-in-git/) - While Git is very good at compressing text files, when a Git repository has a deep history, the need...

63. [Professional Services: Workshop 2 - How to keep Git monorepos manageable](https://www.youtube.com/watch?v=bk7akV8nyAM) - Is your Git repository a pain to work with because every operation takes ages? In this Workshop, you...

64. [Docker Compose organized naming convention](http://gw.tnode.com/docker/docker-compose-organized/) - Use Docker Compose and an organized naming convention to keep track of your containers.

65. [Solved: Managing Docker Composes via GitOps – Conops ...](https://techresolve.blog/2026/03/04/managing-docker-composes-via-gitops-conops/) - Unlock the power of GitOps for your Docker Compose workflows. Learn three methods to stop managing s...

66. [Organizing Your Application and Infrastructure As Code / Docker Files #docker #iac](https://www.youtube.com/watch?v=SU2ZvZXIasM) - Let's discuss a few common ways to organize your "application code" (e.g., .NET, python, php...) and...

67. [GitHub - jsJack/docker-compose: Docker compose files used on my personal infrastructure](https://github.com/jsJack/docker-compose) - Docker compose files used on my personal infrastructure - jsJack/docker-compose

