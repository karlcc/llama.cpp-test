# llama.cpp Multi-Backend Build System

A multi-backend build and benchmark system for llama.cpp configured for Apple Silicon. Builds both Metal and Vulkan backends from source for performance comparison.

## Quick Start

```bash
# Clone/update llama.cpp from GitHub
make sync-source

# Build all backends (auto-syncs if needed)
make build

# Run benchmark comparison
make bench

# Start servers
make start-vulkan    # Port 8081
make start-metal     # Port 8082

# Check status
make status

# Stop all
make stop
```

## Directory Structure

```
.
├── Makefile                 # Main build system
├── Makefile.local           # Your custom settings (optional, git-ignored)
├── README.md                # This file
├── CLAUDE.local.md          # Project documentation for Claude Code
├── llama.cpp/               # Source code (git-ignored, synced from GitHub)
│   ├── CMakeLists.txt
│   ├── ggml/
│   ├── src/
│   └── ...
├── build/                   # Build outputs (git-ignored)
│   ├── vulkan/
│   │   └── bin/
│   │       ├── llama-server
│   │       ├── llama-bench
│   │       └── llama-cli
│   └── metal/
│       └── bin/
│           ├── llama-server
│           ├── llama-bench
│           └── llama-cli
├── benchmark-results/       # Benchmark outputs (git-ignored)
├── logs/                    # Server logs (git-ignored)
└── .pids/                   # Process IDs (git-ignored)
```

**Key Points:**
- ✅ **`llama.cpp/` NOT tracked in git** - synced from GitHub on demand
- ✅ **All builds at root level** - in `build/vulkan/` and `build/metal/`
- ✅ **All outputs at root level** - benchmarks, logs, pids
- ✅ **Simple commands** - just `make` from the root directory
- ✅ **Always up-to-date** - `make sync-source` pulls latest from GitHub

## All Available Commands

```bash
# Show help
make help

# Source management
make sync-source         # Clone/update llama.cpp from GitHub

# Build commands
make build               # Build all backends
make build-vulkan        # Build Vulkan only
make build-metal         # Build Metal only
make rebuild             # Clean and rebuild all
make clean               # Remove build directories

# Server commands
make start-vulkan        # Start Vulkan server (port 8081)
make start-metal         # Start Metal server (port 8082)
make stop                # Stop all servers
make stop-vulkan         # Stop Vulkan server
make stop-metal          # Stop Metal server
make restart-vulkan      # Restart Vulkan server
make restart-metal       # Restart Metal server
make status              # Check server status
make logs-vulkan         # Tail Vulkan logs
make logs-metal          # Tail Metal logs

# Benchmark commands
make bench               # Quick comparison
make benchmark-vulkan    # Benchmark Vulkan only
make benchmark-metal     # Benchmark Metal only
make benchmark-all       # Run one Metal + one Vulkan benchmark
make benchmark-compare   # Detailed side-by-side comparison

# Test commands
make test-vulkan         # Test Vulkan server
make test-metal          # Test Metal server
make test                # Test all servers

# Info commands
make info                # Show system info
make config              # Show configuration
make list-results        # List benchmark results
```

## Configuration

Create `Makefile.local` to customize settings:

```makefile
# Example Makefile.local
MODEL_PATH := ~/models/my-model.gguf
VULKAN_PORT := 9000
METAL_PORT := 9001
CTX_SIZE := 8192
GPU_LAYERS := 99
BENCH_REPETITIONS := 5
```

### Available Variables

```makefile
# Model settings
MODEL_PATH               # Path to .gguf model
MODEL_NAME               # Model name for API requests

# Server settings
VULKAN_PORT              # Default: 8081
METAL_PORT               # Default: 8082
CTX_SIZE                 # Context size (default: 4096)
N_PARALLEL               # Concurrent requests (default: 4)
GPU_LAYERS               # GPU offload layers (default: 99)

# Benchmark settings
BENCH_PROMPT_TOKENS      # Prompt size (default: 512)
BENCH_GEN_TOKENS         # Generation size (default: 128)
BENCH_REPETITIONS        # Repetitions (default: 3)

# Build settings
CMAKE_BUILD_TYPE         # Release or Debug
NUM_CORES                # Build parallelism (auto-detected)
```

## Example Workflows

### Initial Setup
```bash
cd /Users/karlchow/Desktop/code/llama.cpp-test

# Clone/update llama.cpp from GitHub
make sync-source

# Build everything
make build

# Check what was built
make info

# Run quick benchmark
make bench
```

### Development
```bash
# Update to latest llama.cpp
make sync-source

# Rebuild with latest changes
make rebuild

# Start Vulkan server for testing
make start-vulkan

# Test it with curl
curl http://localhost:8081/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{"model":"gemma-3-1b-it","messages":[{"role":"user","content":"Hi!"}]}'

# View logs
make logs-vulkan

# Stop when done
make stop-vulkan
```

### Benchmarking
```bash
# Quick comparison (default: 512 prompt, 128 generation)
make bench

# Custom parameters
make bench \
  BENCH_PROMPT_TOKENS=1024 \
  BENCH_GEN_TOKENS=256 \
  BENCH_REPETITIONS=5

# Run one Metal + one Vulkan benchmark
make benchmark-all

# View results
make list-results
ls -lh benchmark-results/
```

## Server API Usage

Both servers provide OpenAI-compatible APIs:

```bash
# Vulkan server (port 8081)
curl http://localhost:8081/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gemma-3-1b-it",
    "messages": [{"role": "user", "content": "Hello!"}],
    "max_tokens": 100
  }'

# Metal server (port 8082)
curl http://localhost:8082/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gemma-3-1b-it",
    "messages": [{"role": "user", "content": "Hello!"}],
    "max_tokens": 100
  }'
```

## Deploy to Another Machine

```bash
# 1. Clone this repository
git clone <your-repo-url> llama-workspace
cd llama-workspace

# 2. Install dependencies (macOS)
brew install cmake vulkan-headers vulkan-loader molten-vk

# 3. Configure (optional)
cat > Makefile.local <<EOF
MODEL_PATH := ~/models/my-model.gguf
VULKAN_PORT := 8081
METAL_PORT := 8082
EOF

# 4. Build (automatically syncs llama.cpp from GitHub)
make build

# 5. Test
make bench
make start-metal
```

**Note**: The `llama.cpp/` directory is NOT included in git. It will be automatically cloned from GitHub when you run `make build` or `make sync-source`.

## Troubleshooting

### Check System Status
```bash
make info
```

### View Configuration
```bash
make config
```

### Clean and Rebuild
```bash
make clean
make build
```

### View Logs
```bash
make logs-vulkan
make logs-metal
```

### Port Already in Use
```bash
# Check what's using the port
lsof -i :8081

# Use different port
make start-vulkan VULKAN_PORT=9000
```

## Why This Structure?

### Benefits
1. **Source Sync from GitHub**: `llama.cpp/` NOT tracked in git, always fresh from upstream
2. **Organized Builds**: All build artifacts in `build/` at root level
3. **Simple Commands**: No need for complex build scripts
4. **Easy to Deploy**: Clone repo + `make build` on any machine
5. **Always Up-to-Date**: `make sync-source` pulls latest llama.cpp
6. **Gitignore Friendly**: Generated files properly ignored

### Architecture

**This System**:
```
.
├── Makefile              # Build orchestration
├── .gitignore            # Ignores llama.cpp/, build/, logs/, etc.
├── llama.cpp/            # NOT IN GIT (synced from GitHub)
├── build/                # NOT IN GIT (build outputs)
│   ├── vulkan/
│   └── metal/
├── benchmark-results/    # NOT IN GIT (benchmark outputs)
└── logs/                 # NOT IN GIT (server logs)
```

**What's Actually Tracked in Git**:
- `Makefile` - Build system
- `README.md` - Documentation
- `.gitignore` - Ignore rules
- `CLAUDE.local.md` - Project documentation
- *(optionally)* Any custom scripts you create

**What's NOT Tracked**:
- `llama.cpp/` - Synced from GitHub
- `build/` - Build outputs
- `benchmark-results/` - Benchmark data
- `logs/` - Runtime logs
- `.pids/` - Process IDs
- `Makefile.local` - Your local config

## Getting Help

```bash
# Show all commands
make help

# Show system info
make info

# Show configuration
make config
```

##License

Same as llama.cpp project.
